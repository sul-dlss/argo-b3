# frozen_string_literal: true

module MultiItemDeposit
  # The deposit status of a Submitted Multi-Item Deposit's MID Item Deposits, as shown on its page: how many are in
  # each group of statuses (ObjectStatusPresenter::STATUS_GROUPS), and their objects sorted by group.
  class DepositStatus
    # @param item_deposit_actions [Array<ItemDepositAction>] every MID Item Deposit, in manifest order
    # @param object_status_presenters [Array<ObjectStatusPresenter>] the MID Item Deposits' objects in manifest order,
    #   omitting any without a Solr doc (see ObjectStatusPresentersBuilder)
    def initialize(item_deposit_actions:, object_status_presenters:)
      @item_deposit_actions = item_deposit_actions
      @object_status_presenters = object_status_presenters
    end

    # @return [Integer] the number of MID Item Deposits, including those whose objects are not yet in Solr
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
                          .filter_map do |item_deposit_action, index|
                            presenter = presenters_by_druid[item_deposit_action.druid]
                            [presenter, [groups.index(group_for(item_deposit_action)), index]] if presenter
                          end
                          .sort_by(&:last)
                          .map(&:first)
    end

    private

    attr_reader :item_deposit_actions, :object_status_presenters

    # A Deposit start failure is In Error, though its object's status is its version's (e.g., registered).
    # An object not yet in Solr is counted as in progress.
    def group_for(item_deposit_action)
      return :errors if item_deposit_action.deposit_errors.any?

      presenters_by_druid[item_deposit_action.druid]&.status_group || :in_progress
    end

    def presenters_by_druid
      @presenters_by_druid ||= object_status_presenters.index_by(&:druid)
    end
  end
end
