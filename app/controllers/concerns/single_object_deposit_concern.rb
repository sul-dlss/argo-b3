# frozen_string_literal: true

# Concern for a controller that starts a Single-Object Deposit: tracks it for the depositing user, so that they and
# any additional recipients are notified of its outcome (see TrackedDeposit). Tracking happens here, at the call site,
# rather than in the services that deposit (e.g., Sdr::DepositDraftService), which Bulk Action Object Deposits and
# MID Item Deposits also use.
module SingleObjectDepositConcern
  extend ActiveSupport::Concern

  private

  # @param druid [String]
  # @param version [Integer] the version deposited: of the saved cocina object, since saving may open a new version
  # @param recipients [Enumerable<User>] the additional recipients (see DepositRecipientsFormConcern)
  def track_single_object_deposit!(druid:, version:, recipients: [])
    TrackedDeposit.track!(druid:, version:, user: current_user, recipients:)
  end
end
