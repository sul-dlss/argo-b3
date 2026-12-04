# frozen_string_literal: true

module MultiItemDeposit
  # The deposit status of a Submitted Multi-Item Deposit's MID Item Deposits, as shown on its page: how many are in
  # each group of statuses (ObjectStatusPresenter::STATUS_GROUPS), and their objects sorted by group.
  class DepositStatus
    # @param item_deposit_actions [Array<ItemDepositAction>] every MID Item Deposit, in manifest order
    # @param object_status_presenters [Array<ObjectStatusPresenter>] the MID Item Deposits' objects in manifest order
    def initialize(item_deposit_actions:, object_status_presenters:)
      @item_deposit_actions = item_deposit_actions
      @object_status_presenters = object_status_presenters
    end

    # @return [Integer] the number of MID Item Deposits
    def item_count
      item_deposit_actions.size
    end

    # @return [Hash<Symbol, Integer>] the number of MID Item Deposits in each group, keyed and ordered as
    #   STATUS_GROUPS, adding up to item_count
    def counts
      tally = item_deposit_actions.map { |item_deposit_action| group_for(item_deposit_action) }.tally
      ObjectStatusPresenter::STATUS_GROUPS.keys.index_with { |group| tally.fetch(group, 0) }
    end

    # @return [Array<ObjectStatusPresenter>] in the order of STATUS_GROUPS, keeping manifest order within each group
    def sorted_object_status_presenters
      groups = ObjectStatusPresenter::STATUS_GROUPS.keys
      item_deposit_actions.each_with_index
                          .map do |item_deposit_action, index|
                            [presenters_by_druid.fetch(item_deposit_action.druid),
                             [groups.index(group_for(item_deposit_action)), index]]
                          end
                          .sort_by(&:last)
                          .map(&:first)
    end

    private

    attr_reader :item_deposit_actions, :object_status_presenters

    # A Deposit start failure is In Error, though its object's status is its version's (e.g., registered).
    def group_for(item_deposit_action)
      return :errors if item_deposit_action.deposit_errors.any?

      presenters_by_druid.fetch(item_deposit_action.druid).status_group
    end

    def presenters_by_druid
      @presenters_by_druid ||= object_status_presenters.index_by(&:druid)
    end
  end
end
