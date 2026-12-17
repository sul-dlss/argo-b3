# frozen_string_literal: true

module MultiItemDeposit
  # Renders a summary of a Multi-Item Deposit's Item Deposits with their discovery errors and warnings.
  class DiscoverySummaryTableComponent < ApplicationComponent
    def initialize(multi_item_deposit_action:)
      @multi_item_deposit_action = multi_item_deposit_action
      super()
    end

    # @return [Array<ItemDepositAction>] the Item Deposits with errors, then with warnings, then the rest;
    #   each in manifest order
    def item_deposit_actions
      @item_deposit_actions ||= @multi_item_deposit_action.item_deposit_actions.sort_by do |item_deposit_action|
        [status_rank(item_deposit_action), item_deposit_action.manifest_line_number]
      end
    end

    def bare_druid(item_deposit_action)
      DruidSupport.bare_druid_from(item_deposit_action.druid)
    end

    def label
      t('multi_item_deposit.summary.label')
    end

    private

    def status_rank(item_deposit_action)
      return 0 if item_deposit_action.discovery_errors.any?
      return 1 if item_deposit_action.discovery_warnings.any?

      2
    end
  end
end
