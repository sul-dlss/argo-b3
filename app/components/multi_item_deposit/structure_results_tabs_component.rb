# frozen_string_literal: true

module MultiItemDeposit
  # Renders the results of checking a Multi-Item Deposit's files (structuring) in tabs: Results (the summary and the
  # summary table) and, when there are any, File changes. Results is selected when the page loads.
  class StructureResultsTabsComponent < ApplicationComponent
    # @param multi_item_deposit_action [MultiItemDepositAction]
    # @param summary [StructureResults::Summary] the totals, loaded by the controller
    # @param first_file_changes [StructureResults::FirstFileChanges] the file changes to display, loaded by the
    #   controller
    def initialize(multi_item_deposit_action:, summary:, first_file_changes:)
      @multi_item_deposit_action = multi_item_deposit_action
      @summary = summary
      @first_file_changes = first_file_changes
      super()
    end

    attr_reader :multi_item_deposit_action, :summary, :first_file_changes

    def file_changes?
      first_file_changes.file_changes.any?
    end

    def structural_csv_path
      helpers.structural_csv_multi_item_deposit_action_path(multi_item_deposit_action)
    end
  end
end
