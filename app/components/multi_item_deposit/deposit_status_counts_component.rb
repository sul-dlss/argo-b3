# frozen_string_literal: true

module MultiItemDeposit
  # Renders boxes counting a Multi-Item Deposit's MID Item Deposits: all of them, then those in each status group
  # (ObjectStatusPresenter::STATUS_GROUPS), so that the groups add up to the number of items.
  class DepositStatusCountsComponent < ApplicationComponent
    # The order of the boxes after the number of items.
    GROUPS = %i[in_progress errors not_deposited complete].freeze

    # @param item_statuses [Array<ObjectStatusPresentersBuilder::ItemStatus>] the MID Item Deposits' statuses
    def initialize(item_statuses:)
      @item_statuses = item_statuses
      super()
    end

    def item_count
      helpers.number_with_delimiter(item_statuses.size)
    end

    def count(group)
      helpers.number_with_delimiter(group_counts.fetch(group, 0))
    end

    def heading(group)
      t("multi_item_deposit.deposit_status.counts.#{group}")
    end

    # As in the Discovery and File Check summaries, the error count is red when there are errors, otherwise green.
    def classes(group)
      return [] unless group == :errors

      group_counts.fetch(group, 0).positive? ? 'text-danger' : 'text-success'
    end

    private

    attr_reader :item_statuses

    def group_counts
      @group_counts ||= item_statuses.map(&:status_group).tally
    end
  end
end
