# frozen_string_literal: true

module MultiItemDeposit
  # Builds the ObjectStatusPresenters for a Multi-Item Deposit's MID Item Deposits, retrieving the Solr docs
  # and version statuses in bulk, and pairs each MID Item Deposit with its presenter.
  class ObjectStatusPresentersBuilder
    FIELDS = [Search::Fields::ID, Search::Fields::WORKFLOW_ERRORS].freeze
    GROUP_RANKS = ObjectStatusPresenter::STATUS_GROUPS.keys.each_with_index.to_h.freeze

    # A MID Item Deposit and the presenter of its object's status, which is nil when the object is not yet in Solr.
    ItemStatus = Data.define(:item_deposit_action, :object_status_presenter) do
      # @return [Symbol, nil] the status, or nil when the object is not yet in Solr
      def status
        object_status_presenter&.status
      end

      # A MID Item Deposit with deposit errors (e.g., a Deposit start failure) is In Error, whatever its object status.
      # @return [Symbol] the key of the ObjectStatusPresenter::STATUS_GROUPS group of the status
      def status_group
        return :errors if item_deposit_action.deposit_errors.any?

        object_status_presenter&.status_group || :in_progress
      end
    end

    def self.call(...)
      new(...).call
    end

    # @param item_deposit_actions [Enumerable<ItemDepositAction>] the MID Item Deposits, in manifest order
    # @param initiating [Boolean] true if the Multi-Item Deposit's deposit is being initiated
    def initialize(item_deposit_actions:, initiating:)
      @item_deposit_actions = item_deposit_actions
      @initiating = initiating
    end

    # Sorted by status group (ObjectStatusPresenter::STATUS_GROUPS: errors, not deposited, in progress, then complete),
    # then in the order given. A MID Item Deposit whose object is not yet in Solr is in progress.
    # @return [Array<ItemStatus>] a status for every MID Item Deposit
    def call
      item_statuses = item_deposit_actions.map do |item_deposit_action|
        ItemStatus.new(item_deposit_action:, object_status_presenter: presenter_for(item_deposit_action))
      end
      item_statuses.each_with_index
                   .sort_by { |item_status, index| [GROUP_RANKS.fetch(item_status.status_group), index] }
                   .map(&:first)
    end

    private

    attr_reader :item_deposit_actions, :initiating

    # An Item Deposit with deposit errors has failed rather than waiting to be initiated.
    def initiating?(item_deposit_action)
      initiating && item_deposit_action.deposit_errors.empty?
    end

    def presenter_for(item_deposit_action)
      druid = item_deposit_action.druid
      document = documents_by_druid[druid]
      return unless document

      ObjectStatusPresenter.new(solr_doc: document,
                                version_service: Sdr::VersionService.new(druid:, status: version_statuses[druid]),
                                content: item_deposit_action.content,
                                initiating: initiating?(item_deposit_action))
    end

    def druids
      @druids ||= item_deposit_actions.map(&:druid)
    end

    # The owner of the Multi-Item Deposit was authorized for these objects during discovery.
    def documents_by_druid
      return {} if druids.empty?

      @documents_by_druid ||= Searchers::ItemByDruid.call(druids:, user_scope: nil, fields: FIELDS)
                                                    .index_by(&:druid)
    end

    def version_statuses
      @version_statuses ||= Sdr::VersionService.statuses(druids:)
    end
  end
end
