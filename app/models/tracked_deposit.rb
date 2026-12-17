# frozen_string_literal: true

# A Deposit started in Argo-B3, remembered from when it starts until it is Complete, so that its outcome can be
# reported to the depositing user and, for a Single-Object Deposit, to the additional recipients the depositing user
# chose (see PollTrackedDepositsJob). Tracking ends by destroying the record.
#
# A Tracked Deposit is In Error while its staging has failed (staging_failed_at) or a Process is in error
# (process_errored_at). Each time it goes In Error for either cause, the depositing user and recipients are notified
# (DepositFailedNotifier); the times let the Notification's delayed email tell whether it has left In Error since.
#
# A MID Item Deposit's Tracked Deposit belongs to its ItemDepositAction, and a Bulk Action Object Deposit's to its
# BulkAction. Neither notifies on its own: its errors are recorded the same way, and it counts toward its Multi-Item
# Deposit's or Bulk Action's settling (see Settleable).
class TrackedDeposit < ApplicationRecord
  CAUSES = %w[staging process].freeze

  belongs_to :user
  belongs_to :item_deposit_action, optional: true
  belongs_to :bulk_action, optional: true
  has_many :tracked_deposit_recipients, dependent: :delete_all
  has_many :recipients, through: :tracked_deposit_recipients, source: :user

  scope :in_error, -> { where.not(staging_failed_at: nil).or(where.not(process_errored_at: nil)) }
  scope :not_in_error, -> { where(staging_failed_at: nil, process_errored_at: nil) }

  # Starts tracking the Deposit of a version. Depositing the same version again (e.g., after staging failed) tracks
  # it for the user who deposited it last. Depositing a MID Item Deposit's or Bulk Action Object Deposit's version
  # again from manage files keeps it part of its Multi-Item Deposit or Bulk Action, so that the retry counts toward
  # its settling; depositing it again from a Multi-Item Deposit or Bulk Action moves it to that one. The recipients
  # are those chosen for the latest Deposit, since they are chosen afresh for each Deposit.
  # @param druid [String]
  # @param version [Integer] the version being deposited
  # @param user [User] the depositing user
  # @param item_deposit_action [ItemDepositAction, nil] the MID Item Deposit, if the Deposit is one
  # @param bulk_action [BulkAction, nil] the Bulk Action, if the Deposit is a Bulk Action Object Deposit
  # @param recipients [Enumerable<User>] the additional recipients of a Single-Object Deposit's Notifications
  def self.track!(druid:, version:, user:, item_deposit_action: nil, bulk_action: nil, recipients: []) # rubocop:disable Metrics/ParameterLists
    attributes = { druid:, version:, user_id: user.id }
    if item_deposit_action || bulk_action
      attributes[:item_deposit_action_id] = item_deposit_action&.id
      attributes[:bulk_action_id] = bulk_action&.id
    end
    # An upsert, so that concurrent deposits of the same version (e.g., a double submit) can't violate the unique index.
    id = upsert(attributes, unique_by: %i[druid version], update_only: attributes.keys - %i[druid version], # rubocop:disable Rails/SkipsModelValidations
                            returning: :id).first.fetch('id')
    replace_recipients!(tracked_deposit_id: id, recipient_ids: recipients.map(&:id) - [user.id])
  end

  # Inserted without replacing existing rows, so that concurrent deposits can't violate the unique index.
  def self.replace_recipients!(tracked_deposit_id:, recipient_ids:)
    TrackedDepositRecipient.where(tracked_deposit_id:).where.not(user_id: recipient_ids).delete_all
    return if recipient_ids.empty?

    TrackedDepositRecipient.insert_all(recipient_ids.map { |user_id| { tracked_deposit_id:, user_id: } }, # rubocop:disable Rails/SkipsModelValidations
                                       unique_by: %i[tracked_deposit_id user_id])
  end
  private_class_method :replace_recipients!

  # A Process of the object in error is retried (or skipped or completed) in Argo-B3, so any Multi-Item Deposit or
  # Bulk Action the object's Deposit belongs to has unsettled. The next poll finds whether a Process is still in error.
  # @param druid [String]
  def self.process_retried!(druid:)
    unsettle!(where(druid:))
  end

  # @param tracked_deposits [ActiveRecord::Relation<TrackedDeposit>]
  def self.unsettle!(tracked_deposits)
    item_deposit_actions = ItemDepositAction.where(id: tracked_deposits.select(:item_deposit_action_id))
    MultiItemDepositAction.unsettle!(item_deposit_actions.select(:multi_item_deposit_action_id))
    BulkAction.unsettle!(tracked_deposits.where.not(bulk_action_id: nil).select(:bulk_action_id))
  end
  private_class_method :unsettle!

  # @param druid [String]
  # @return [TrackedDeposit, nil] the Tracked Deposit of the object's latest tracked version
  def self.latest_for(druid:)
    where(druid:).order(:version).last
  end

  # Staging is retried (by saving or depositing from manage files), so no Deposit of the object is In Error from
  # staging any longer.
  # @param druid [String]
  def self.staging_retried!(druid:)
    staging_failed = where(druid:).where.not(staging_failed_at: nil)
    unsettle!(staging_failed)
    staging_failed.update_all(staging_failed_at: nil) # rubocop:disable Rails/SkipsModelValidations
  end

  # @return [Boolean] true if it is a MID Item Deposit or a Bulk Action Object Deposit, which counts toward its
  #   Multi-Item Deposit's or Bulk Action's settling rather than notifying on its own
  def settles_with_group?
    item_deposit_action_id.present? || bulk_action_id.present?
  end

  # @param status [Dor::Services::Client::ObjectVersion::VersionStatus, nil] the object's version status; nil if the
  #   object was not found
  # @return [Boolean] true if the tracked version has finished accessioning
  def complete?(status)
    return false unless status

    # A later version can be opened only once the tracked version has finished accessioning.
    status.version > version || (status.version == version && status.closed? && !status.accessioning?)
  end

  # @param status [Dor::Services::Client::ObjectVersion::VersionStatus, nil] the object's version status; nil if the
  #   object was not found
  # @return [Boolean] true if the tracked version is no longer in flight, e.g., the object was purged or the draft
  #   discarded
  def abandoned?(status)
    status.nil? || status.version < version
  end

  # A text extraction workflow started on a closed object opens the tracked version itself, once its first Process
  # runs; until then, the object is a version behind.
  # @param status [Dor::Services::Client::ObjectVersion::VersionStatus, nil] the object's version status
  # @return [Boolean] true if the object is one version behind the tracked version, which a workflow may yet open
  def awaiting_open?(status)
    status.present? && status.version == version - 1
  end

  # Records that staging failed during the Deposit, and notifies the depositing user and recipients (one that settles
  # with a group notifies only its recipients, if any).
  # @param title [String, nil] the object's title; nil only when it settles with a group
  # @param error_summary [String, nil] what went wrong and what to do about it; nil only when it settles with a group
  # @return [Boolean] true if the depositing user was notified
  def staging_failed!(title: nil, error_summary: nil)
    went_in_error!(cause: 'staging', title:, error_summary:)
  end

  # Records the tracked version's Processes in error found while polling. Notifies the depositing user and recipients
  # when the Deposit goes from no Process in error to some, including after a failed retry; does nothing while the
  # errors persist.
  # @param process_errors [Array<Dor::Services::Client::Objects::WorkflowError>] the object's Processes in error
  # @param title [String] the object's title
  def process_errors_found!(process_errors:, title:)
    own_errors = own_process_errors(process_errors)
    if own_errors.empty?
      update!(process_errored_at: nil) if process_errored_at
    elsif process_errored_at.nil?
      error_summary = own_errors.map { |process_error| Sdr::WorkflowService.process_error_summary(process_error) }
      went_in_error!(cause: 'process', title:, error_summary: error_summary.join('; '))
    end
  end

  # Earlier versions' Processes in error don't count toward the Deposit.
  # @param process_errors [Array<Dor::Services::Client::Objects::WorkflowError>] the object's Processes in error
  # @return [Array<Dor::Services::Client::Objects::WorkflowError>] those for the tracked version
  def own_process_errors(process_errors)
    process_errors.select { |process_error| process_error.version == version }
  end

  # @param cause [String] one of CAUSES
  # @param time [Time]
  # @return [Boolean] true if the Deposit has been In Error for the cause since (at or before) the time, i.e., it has
  #   not left In Error for that cause since
  def in_error_since?(cause:, time:)
    errored_at = cause == 'staging' ? staging_failed_at : process_errored_at
    errored_at.present? && !errored_at.after?(time)
  end

  # A MID Item Deposit or Bulk Action Object Deposit counts toward its group's settling rather than notifying its
  # depositing user, but its object deposited again from manage files notifies the recipients chosen then.
  # @return [Array<User>] the depositing user (unless it settles with a group), followed by the additional recipients
  def notified_users
    settles_with_group? ? recipients.to_a : [user, *recipients]
  end

  # @return [Hash] the Notification params identifying the depositing user (see ApplicationNotifier)
  def depositor_params
    { depositor_id: user_id, depositor_name: user.name }
  end

  private

  # The time is recorded before notifying, so that it precedes the Notification; if notifying fails, it is cleared,
  # so that the next error (or, for Processes, the next poll) notifies. A MID Item Deposit or Bulk Action Object
  # Deposit never notifies its depositing user, only any additional recipients.
  # @return [Boolean] true if the depositing user was notified
  def went_in_error!(cause:, title:, error_summary:)
    attribute = cause == 'staging' ? :staging_failed_at : :process_errored_at
    update!(attribute => Time.current)
    users = notified_users
    return false if users.empty?

    DepositFailedNotifier.with(druid:, version:, title:, cause:, error_summary:, **depositor_params)
                         .deliver(users, queue: :real_time)
    !settles_with_group?
  rescue StandardError
    update!(attribute => nil)
    raise
  end
end
