# frozen_string_literal: true

module MultiItemDeposit
  # Renders the deposit status of a Submitted Multi-Item Deposit: its heading, with a link to download the report,
  # and a box for the number of MID Item Deposits and for the number in each group of statuses. The description and
  # the MID Item Deposits' table are rendered by the page.
  class DepositStatusComponent < ApplicationComponent
    renders_one :description

    # The groups (ObjectStatusPresenter::STATUS_GROUPS) in the order of their boxes, from in progress to complete.
    BOX_GROUPS = %i[in_progress errors not_deposited complete].freeze

    # @param multi_item_deposit_action [MultiItemDepositAction]
    # @param deposit_status [DepositStatus]
    def initialize(multi_item_deposit_action:, deposit_status:)
      @multi_item_deposit_action = multi_item_deposit_action
      @deposit_status = deposit_status
      super()
    end

    def report_path
      helpers.deposit_report_multi_item_deposit_action_path(@multi_item_deposit_action)
    end

    # @return [Array<Hash>] each box's heading, count, and classes, in order: the number of items, then each group
    def boxes
      counts = @deposit_status.counts
      group_boxes = BOX_GROUPS.map do |group|
        count = counts.fetch(group)
        { heading: t("multi_item_deposit.deposit_status.counts.#{group}"), count:,
          classes: group_classes(group, count) }
      end
      [{ heading: t('multi_item_deposit.deposit_status.counts.item_count'), count: @deposit_status.item_count },
       *group_boxes]
    end

    delegate :id, to: :@multi_item_deposit_action

    private

    # As in the Discovery Summary's errors box
    def group_classes(group, count)
      return [] unless group == :errors

      count.positive? ? 'text-danger' : 'text-success'
    end
  end
end
