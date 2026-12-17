# frozen_string_literal: true

module MultiItemDeposit
  # The results of checking a Multi-Item Deposit's files (structuring), as shown in its summary, summary table,
  # file changes, and reports.
  class StructureResults
    # The totals shown in the summary of the results.
    # @!attribute item_count [Integer] the number of Item Deposits
    # @!attribute items_with_errors_count [Integer] the number of Item Deposits with structure errors
    # @!attribute file_count [Integer] the number of files discovered for the Item Deposits
    # @!attribute file_size [Integer] the total size in bytes of those files
    # @!attribute mime_types [Array<String>] each MIME type of those files once, alphabetically
    Summary = Data.define(:item_count, :items_with_errors_count, :file_count, :file_size, :mime_types)

    # A file that an Item Deposit will add, delete, or update in its existing Item.
    # @!attribute druid [String]
    # @!attribute filepath [String]
    # @!attribute change_type [String] an ItemDepositFileChange change type (added, deleted, or updated)
    FileChange = Data.define(:druid, :filepath, :change_type)

    # The first file changes, and whether there are more.
    # @!attribute file_changes [Array<FileChange>] in manifest order, then filepath order
    # @!attribute truncated [Boolean] true when there are more file changes than these
    FirstFileChanges = Data.define(:file_changes, :truncated) do
      alias_method :truncated?, :truncated
    end

    # The number of Item Deposits whose file changes are read at a time for the file changes report.
    FILE_CHANGES_BATCH_SIZE = 100

    # @param multi_item_deposit_action [MultiItemDepositAction]
    def initialize(multi_item_deposit_action:)
      @multi_item_deposit_action = multi_item_deposit_action
    end

    # @return [Array<ItemDepositAction>] the Item Deposits with errors, then with warnings, then the rest;
    #   each in manifest order
    def item_deposit_actions
      @item_deposit_actions ||= @multi_item_deposit_action.item_deposit_actions.sort_by do |action|
        [status_rank(action), action.manifest_line_number]
      end
    end

    # @return [Integer] the number of files discovered for the Item Deposit
    def file_count(item_deposit_action)
      file_counts_by_content_id.fetch(item_deposit_action.content_id, 0)
    end

    # The file count is the sum of the summary table's counts.
    # @return [Summary]
    def summary
      Summary.new(item_count: item_deposit_actions.size,
                  items_with_errors_count:,
                  file_count: file_counts_by_content_id.values.sum,
                  file_size: content_file_binaries.sum(:size),
                  mime_types:)
    end

    # One more than the limit is read, to tell whether there are more.
    # @param limit [Integer] the most file changes to return
    # @return [FirstFileChanges]
    def first_file_changes(limit:)
      file_changes = pluck_file_changes(ordered_file_changes.limit(limit + 1))
      FirstFileChanges.new(file_changes: file_changes.first(limit), truncated: file_changes.size > limit)
    end

    # Reads the Item Deposits' file changes in batches, since there may be very many.
    # @yieldparam file_change [FileChange] in manifest order, then filepath order
    def each_file_change(&)
      @multi_item_deposit_action.item_deposit_actions.order(:manifest_line_number).pluck(:id)
                                .each_slice(FILE_CHANGES_BATCH_SIZE) do |item_deposit_action_ids|
        pluck_file_changes(ordered_file_changes.where(item_deposit_action_id: item_deposit_action_ids)).each(&)
      end
    end

    private

    def ordered_file_changes
      ItemDepositFileChange.joins(:item_deposit_action)
                           .where(item_deposit_actions: { multi_item_deposit_action_id: @multi_item_deposit_action.id })
                           .order(item_deposit_actions: { manifest_line_number: :asc }, filepath: :asc)
    end

    def pluck_file_changes(relation)
      relation.pluck('item_deposit_actions.druid', :filepath, :change_type)
              .map { |druid, filepath, change_type| FileChange.new(druid:, filepath:, change_type:) }
    end

    # Warnings don't count, as in the summary table, where only errors make an Item Deposit's status not OK.
    def items_with_errors_count
      item_deposit_actions.count { |item_deposit_action| item_deposit_action.structure_errors.any? }
    end

    def mime_types
      content_file_binaries.distinct.pluck(:mime_type).compact.sort
    end

    def status_rank(item_deposit_action)
      return 0 if item_deposit_action.structure_errors.any?
      return 1 if item_deposit_action.content_type_structure_warnings.any?

      2
    end

    def content_file_binaries
      ContentFileBinary.where(content_id: item_deposit_actions.filter_map(&:content_id))
    end

    # Counted in one query rather than one per row.
    def file_counts_by_content_id
      @file_counts_by_content_id ||= content_file_binaries.group(:content_id).count
    end
  end
end
