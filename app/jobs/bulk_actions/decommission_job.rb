# frozen_string_literal: true

module BulkActions
  # Bulk action to decommission items (see Sdr::DecommissionService).
  class DecommissionJob < DruidsJob
    def perform(bulk_action:, druids:, jira_ticket:)
      @jira_ticket = jira_ticket
      super
    end

    attr_reader :jira_ticket

    # Decommission a single item
    class JobItem < BaseJobItem
      delegate :jira_ticket, to: :job

      def perform
        return failure!(message: 'Not authorized to decommission') unless allowed_to?(:decommission?, with: AdminPolicy)

        version = Sdr::DecommissionService.call(druid:, jira_ticket:, user_name: user_id, lane_id: 'low')
        return success!(message: 'Already decommissioned') unless version

        track_deposit(version:)
        success!(message: 'Decommissioned and started accessioning')
      rescue Sdr::DecommissionService::CannotDecommissionError => e
        failure!(message: e.message)
      end
    end
  end
end
