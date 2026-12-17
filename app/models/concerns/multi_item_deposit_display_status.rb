# frozen_string_literal: true

# The display status of a Multi-Item Deposit (e.g., for the list of Multi-Item Deposits), and filtering by it.
module MultiItemDepositDisplayStatus
  extend ActiveSupport::Concern

  DISPLAY_STATUSES = {
    'submitted' => 'Submitted',
    'initiating_deposit' => 'Initiating deposit',
    'discovering' => 'Discovering files',
    'structuring' => 'Checking files',
    'not_submitted' => 'Not submitted'
  }.freeze

  # The conditions of the display statuses in order of precedence; a display status applies only when
  # none of the preceding ones do. Not submitted (nil) applies when none of the others do.
  DISPLAY_STATUS_CONDITIONS = {
    'submitted' => { step: 'submitted' },
    'initiating_deposit' => { initiating_deposit_state: 'initiating_depositing' },
    'discovering' => { discovery_state: 'discovering' },
    'structuring' => { structuring_state: 'structuring' },
    'not_submitted' => nil
  }.freeze

  class_methods do
    # @param display_statuses [Array<String>] keys of DISPLAY_STATUSES (others are ignored)
    # @return [ActiveRecord::Relation] the Multi-Item Deposits with any of the display statuses
    def with_display_statuses(display_statuses)
      (display_statuses & DISPLAY_STATUSES.keys).map { |display_status| where_display_status(display_status) }
                                                .reduce(:or) || none
    end

    # @param statuses [Array<String>, nil] keys of DISPLAY_STATUSES; nil for no limit
    # @param submitted_since [ActiveSupport::TimeWithZone, nil] nil for no limit
    # @param user_ids [Array<String>, nil] nil for no limit
    # @return [ActiveRecord::Relation] the Multi-Item Deposits that match the filters
    def filtered(statuses: nil, submitted_since: nil, user_ids: nil)
      relation = all
      relation = relation.where(user_id: user_ids) if user_ids
      relation = relation.with_display_statuses(statuses) if statuses
      relation = relation.where(initiating_deposit_completed_at: submitted_since..) if submitted_since
      relation
    end

    private

    def where_display_status(display_status)
      preceding_conditions = DISPLAY_STATUS_CONDITIONS.values
                                                      .take(DISPLAY_STATUS_CONDITIONS.keys.index(display_status))
      relation = preceding_conditions.reduce(all) do |partial_relation, condition|
        partial_relation.where.not(condition)
      end
      condition = DISPLAY_STATUS_CONDITIONS[display_status]
      condition ? relation.where(condition) : relation
    end
  end

  # @return [String] the key of the Multi-Item Deposit's DISPLAY_STATUSES
  def display_status
    DISPLAY_STATUS_CONDITIONS.find do |_display_status, condition|
      condition.nil? || condition.all? { |attribute, value| public_send(attribute) == value }
    end.first
  end
end
