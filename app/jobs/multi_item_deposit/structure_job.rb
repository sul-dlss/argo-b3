# frozen_string_literal: true

module MultiItemDeposit
  # Structuring for one Item Deposit: builds the file sets and files of its mutable Content from the structural
  # metadata CSV (or else a populator), validates the structure for the content type, and records the file changes
  # (their counts, and for an existing Item, each file).
  class StructureJob < ApplicationJob
    queue_as :background # A single multi-item deposit can spawn many of these jobs so don't want to block real-time.

    # @param item_deposit_action [ItemDepositAction]
    def perform(item_deposit_action:)
      @item_deposit_action = item_deposit_action
      item_deposit_action.assign_attributes(structural_csv_errors: [], content_type_structure_errors: [],
                                            content_type_structure_warnings: [], file_changes: {})

      if content_changed?
        add_error(:object_changed)
      elsif Contents::UnsavedChanges.manage_files?(cocina_object)
        add_error(:unsaved_changes)
      else
        content.content_file_sets.destroy_all
        structure!
        validate_and_record_changes if item_deposit_action.structural_csv_errors.empty?
      end
      save_results!
    rescue StandardError => e
      handle_error(e)
    end

    private

    attr_reader :item_deposit_action

    delegate :druid, :content, :multi_item_deposit_action, to: :item_deposit_action
    delegate :structural_metadata_csv, to: :multi_item_deposit_action

    # The Content is destroyed if it is cleaned up (see ContentCleanupJob) and is immutable once deposited. Any change
    # to the object (e.g., the edit item form, or another Multi-Item Deposit's deposit) changes its lock, so the
    # discovery warnings may no longer hold. A Content that isn't the Multi-Item Deposit's own was discovered before
    # Multi-Item Deposits had their own Contents (when it was shared with manage files).
    def content_changed?
      content.nil? || content.immutable? || !content.multi_item_deposit_purpose? ||
        !LockSupport.same?(content.lock, cocina_object.lock)
    end

    def structure!
      if structural_metadata_csv.present?
        import
      else
        populate
      end
    end

    # When discovered files are missing from the CSV, nothing is imported (since the import would destroy them), but
    # the rows are still validated, so that every problem is reported at once. The missing files are not an error for
    # a row, so they are reported last.
    def import
      return add_error(:no_rows) if rows.empty?

      return add_missing_files_errors if missing_filepaths.any?

      StructuralCsv::Import.call(rows:, content:, content_type:, default_file_access:).or { |errors| add_import_errors(errors) }
    end

    # Validates the rows (without importing them), then adds the missing files error.
    def add_missing_files_errors
      structural_csv_rows = rows.map { |number, csv_row| StructuralCsv::Row.new(number:, csv_row:) }
      content_file_binaries_by_filepath = content.content_file_binaries.index_by(&:filepath)
      add_import_errors(
        StructuralCsv::Validator.call(rows: structural_csv_rows, content_file_binaries_by_filepath:,
                                      separate_shelve: Contents::SeparateShelve.content_type?(content_type),
                                      rights_optional: true)
      )
      add_error(:files_not_in_csv, filepaths: missing_filepaths.sort.join(', '))
    end

    # @param errors [Array<StructuralCsv::ValidationError>]
    def add_import_errors(errors)
      item_deposit_action.structural_csv_errors.concat(
        errors.map { |error| "Row #{error.line_number}: #{error.reason}" }
      )
    end

    # Files get the Object Access when the CSV leaves out the rights columns, as they do from a populator.
    def default_file_access
      Contents::DefaultFileAccess.new(access: cocina_object.access).attributes
    end

    def populate
      selection = Contents::PopulatorSelector.call(content:, cocina_object:, content_type:)
      selection.actual_populator.structure(content:, cocina_object:)
      return unless multi_item_deposit_action.publish_preserve_all?

      content.content_files.update_all(publish: true, preserve: true, shelve: true) # rubocop:disable Rails/SkipsModelValidations
    end

    def validate_and_record_changes
      content.reload
      result = Contents::Validator.call(content:, cocina_object:, content_type:, workflow_context:)
      item_deposit_action.assign_attributes(content_type_structure_errors: result.errors,
                                            content_type_structure_warnings: result.warnings,
                                            file_changes: filepaths_by_change_type.transform_values(&:size))
    end

    # The file changes of an earlier check are replaced, together with the results, so they can't disagree.
    def save_results!
      ItemDepositAction.transaction do
        item_deposit_action.save!
        item_deposit_action.item_deposit_file_changes.delete_all
        insert_file_changes
      end
    end

    # Each file of a new Item is added, so they aren't listed. Inserted in batches, since an Item may have thousands.
    def insert_file_changes
      return if item_deposit_action.initial_version? || !item_deposit_action.structure_built?

      rows = filepaths_by_change_type.flat_map do |change_type, filepaths|
        filepaths.map { |filepath| { item_deposit_action_id: item_deposit_action.id, filepath:, change_type: } }
      end
      # Validations are skipped, as the rows are built here from the structures rather than from user input.
      rows.each_slice(1000) { |batch| ItemDepositFileChange.insert_all!(batch) } # rubocop:disable Rails/SkipsModelValidations
    end

    # Matched by filepath only, so a file in both is updated regardless of whether it changed.
    # @return [Hash{Symbol => Array<String>}] the filepaths for each ItemDepositFileChange change type
    def filepaths_by_change_type
      @filepaths_by_change_type ||= begin
        filepaths = content.content_file_binaries.associated.pluck(:filepath)
        {
          added: filepaths - existing_filepaths,
          deleted: existing_filepaths - filepaths,
          updated: filepaths & existing_filepaths
        }
      end
    end

    # Once each, since neither DSA nor cocina rejects a structure that lists a filename more than once.
    def existing_filepaths
      @existing_filepaths ||= Array(cocina_object.structural&.contains).flat_map do |file_set|
        Array(file_set.structural&.contains).map(&:filename)
      end.uniq
    end

    # Rows keep their line numbers in the whole CSV, so that errors refer to the user's spreadsheet.
    # Druids are compared bare, since the manifest and the CSV may each give them with or without the druid: prefix
    # (e.g., a downloaded template or structural metadata CSV has bare druids).
    # @return [Array<Array(Integer, CSV::Row)>] the rows for this object
    def rows
      @rows ||= CSV.parse(structural_metadata_csv, headers: true).each.with_index(2)
                   .map { |row, number| [number, row] }
                   .select { |_number, row| DruidSupport.bare_druid_from(row['druid']) == bare_druid }
    end

    def bare_druid
      @bare_druid ||= DruidSupport.bare_druid_from(druid)
    end

    # Discovered files must all be in the CSV, since StructuralCsv::Import destroys the files that are omitted.
    def missing_filepaths
      @missing_filepaths ||= content.content_file_binaries.pluck(:filepath) -
                             rows.map { |_number, row| row['filename'] }
    end

    def handle_error(error)
      Rails.logger.error(error.full_message)
      Honeybadger.notify(error)
      record_unexpected_error
    end

    # Unsaved changes are discarded, but the errors and warnings so far are kept. No file changes are listed, since
    # the structure is discarded.
    def record_unexpected_error
      structural_csv_errors = item_deposit_action.structural_csv_errors
      content_type_structure_errors = item_deposit_action.content_type_structure_errors + [message(:unexpected)]
      content_type_structure_warnings = item_deposit_action.content_type_structure_warnings
      item_deposit_action.reload.update!(structural_csv_errors:, content_type_structure_errors:,
                                         content_type_structure_warnings:, file_changes: {})
      item_deposit_action.item_deposit_file_changes.delete_all
    end

    def cocina_object
      @cocina_object ||= Sdr::Repository.find(druid:)
    end

    # The stored content type is the short name (e.g., book), whereas a cocina type URI is expected.
    def content_type
      Cocina::Models::ObjectType[item_deposit_action.content_type]
    end

    # The text extraction File Check configured, which depositing requests for the content type.
    def workflow_context
      Content.workflow_context(
        content_type:,
        **multi_item_deposit_action.slice(:perform_ocr, :ocr_languages, :perform_speech_to_text).symbolize_keys
      )
    end

    def add_error(key, **)
      item_deposit_action.structural_csv_errors << message(key, **)
    end

    def message(key, **)
      I18n.t(key, scope: %i[multi_item_deposit structure errors], **)
    end
  end
end
