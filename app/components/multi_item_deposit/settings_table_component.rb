# frozen_string_literal: true

module MultiItemDeposit
  # Renders the settings of a Submitted Multi-Item Deposit (e.g., its file location and OCR), as chosen in its steps.
  class SettingsTableComponent < ApplicationComponent
    # @param multi_item_deposit_action [MultiItemDepositAction] with its user loaded
    # @param item_deposit_actions [Array<ItemDepositAction>] its MID Item Deposits, loaded, in manifest order
    def initialize(multi_item_deposit_action:, item_deposit_actions:)
      @multi_item_deposit_action = multi_item_deposit_action
      @item_deposit_actions = item_deposit_actions
      super()
    end

    private

    attr_reader :multi_item_deposit_action, :item_deposit_actions

    # As in the Discovery Summary (e.g., "Book, image")
    def content_types
      item_content_types.map { |content_type| ContentTypeSupport.display_name(content_type) }.join(', ').upcase_first
    end

    def file_location
      return multi_item_deposit_action.mount_path unless multi_item_deposit_action.file_location_globus?

      t('multi_item_deposit.settings.values.globus', path: multi_item_deposit_action.globus_path)
    end

    def structural_metadata_csv
      case multi_item_deposit_action.structural_metadata_csv_source
      when 'upload'
        t('multi_item_deposit.settings.values.uploaded',
          filename: multi_item_deposit_action.structural_metadata_csv_filename)
      when 'mount' then t('multi_item_deposit.settings.values.from_file_location')
      else t('multi_item_deposit.settings.values.no')
      end
    end

    # The settings apply only when structuring by content type, not from a structural metadata CSV.
    def publish_preserve
      return not_applicable if multi_item_deposit_action.structural_metadata_csv_source.present?

      key = multi_item_deposit_action.publish_preserve_all ? 'publish_preserve_all' : 'default_by_file_type'
      t("multi_item_deposit.settings.values.#{key}")
    end

    def ocr
      return not_applicable unless item_content_types.intersect?(MultiItemDepositAction::OCR_CONTENT_TYPES)
      return t('multi_item_deposit.settings.values.no') unless multi_item_deposit_action.perform_ocr

      ocr_language_names.join(', ')
    end

    # The languages are stored by their ABBYY identifiers (e.g., 'ArmenianEastern'), so shown as their labels.
    def ocr_language_names
      labels_by_identifier = LanguageSelectorComponent::ABBYY_LANGUAGES.index_by { |label| label.gsub(/[ ()]/, '') }
      multi_item_deposit_action.ocr_languages.map { |identifier| labels_by_identifier.fetch(identifier, identifier) }
    end

    def speech_to_text
      return not_applicable unless item_content_types.intersect?(MultiItemDepositAction.speech_to_text_content_types)

      t("multi_item_deposit.settings.values.#{multi_item_deposit_action.perform_speech_to_text ? 'yes' : 'no'}")
    end

    def version_description
      multi_item_deposit_action.version_description
    end

    def item_count
      helpers.number_with_delimiter(item_deposit_actions.size)
    end

    # Not recorded for deposits whose Discovery completed before it was stored.
    def file_count
      return t('multi_item_deposit.settings.values.not_recorded') if multi_item_deposit_action.file_count.nil?

      helpers.number_with_delimiter(multi_item_deposit_action.file_count)
    end

    # As in the File Check Summary's total size
    def size
      helpers.number_to_human_size(multi_item_deposit_action.size)
    end

    def started_by
      multi_item_deposit_action.user.sunetid
    end

    def started_at
      helpers.format_datetime(multi_item_deposit_action.created_at)
    end

    # When Deposit Initiation finished starting the MID Item Deposits
    def submitted_at
      helpers.format_datetime(multi_item_deposit_action.initiating_deposit_completed_at)
    end

    def updated_at
      helpers.format_datetime(multi_item_deposit_action.updated_at)
    end

    def item_content_types
      @item_content_types ||= item_deposit_actions.filter_map(&:content_type).uniq
    end

    def not_applicable
      t('multi_item_deposit.settings.values.not_applicable')
    end
  end
end
