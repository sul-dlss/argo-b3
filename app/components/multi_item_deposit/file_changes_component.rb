# frozen_string_literal: true

module MultiItemDeposit
  # Renders the files that a Multi-Item Deposit will add, delete, or update in its existing Items, as found by
  # checking files (structuring), with a link to download the report of them all. Only the first are displayed.
  class FileChangesComponent < ApplicationComponent
    DISPLAY_LIMIT = 100

    # @param multi_item_deposit_action [MultiItemDepositAction]
    # @param first_file_changes [StructureResults::FirstFileChanges] the file changes to display (at most
    #   DISPLAY_LIMIT), and whether there are more
    def initialize(multi_item_deposit_action:, first_file_changes:)
      @multi_item_deposit_action = multi_item_deposit_action
      @first_file_changes = first_file_changes
      super()
    end

    delegate :file_changes, :truncated?, to: :@first_file_changes

    def report_path
      helpers.file_changes_report_multi_item_deposit_action_path(@multi_item_deposit_action)
    end

    def bare_druid(file_change)
      DruidSupport.bare_druid_from(file_change.druid)
    end

    def change_type_label(file_change)
      t("multi_item_deposit.file_changes.change_types.#{file_change.change_type}")
    end

    def label
      t('multi_item_deposit.file_changes.label')
    end
  end
end
