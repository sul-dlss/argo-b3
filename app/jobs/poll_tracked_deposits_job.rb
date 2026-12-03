# frozen_string_literal: true

# Recurring job that follows each Tracked Deposit through accessioning, notifying the depositing user (and the
# additional recipients of a Single-Object Deposit) when it is Complete, and when it goes from no Process in error for
# its version (in any workflow) to some. Tracking ends when the Deposit is Complete, or silently when its version is
# no longer in flight (e.g., the object was purged or the draft discarded). A version that a workflow has yet to open
# (a Bulk Action's text extraction) is in flight while that workflow is unfinished. An error does not end tracking.
#
# A MID Item Deposit never notifies on its own: its Process errors are recorded the same way, and once its Tracked
# Deposits are polled, each Multi-Item Deposit that has settled since the last run notifies its owner and additional
# recipients (MultiItemDepositSettledNotifier), until a settled email has gone out for it. Likewise, a Bulk Action
# whose Bulk Action Object Deposits have settled with errors since the last run notifies its owner
# (BulkActionObjectDepositsSettledNotifier); settling with all Complete notifies nothing.
class PollTrackedDepositsJob < ApplicationJob
  queue_as :cleanup
  # Overlapping runs (e.g., when queued behind other jobs) would notify twice.
  limits_concurrency key: 'poll_tracked_deposits', duration: 1.hour

  # Bounds the druids in each Solr titles query, which Solr's maxBooleanClauses limits.
  BATCH_SIZE = 500

  def perform
    TrackedDeposit.includes(:user, :recipients).find_in_batches(batch_size: BATCH_SIZE) { |batch| poll(batch) }
    MultiItemDepositAction.awaiting_settled_email.includes(:user).find_each do |multi_item_deposit_action|
      settle(multi_item_deposit_action, notifier: MultiItemDepositSettledNotifier) do
        notify_multi_item_deposit_settled(multi_item_deposit_action)
      end
    end
    BulkAction.awaiting_settled_email.includes(:user).find_each do |bulk_action|
      settle(bulk_action, notifier: BulkActionObjectDepositsSettledNotifier) do
        notify_bulk_action_object_deposits_settled(bulk_action)
      end
    end
  end

  private

  def poll(tracked_deposits)
    statuses = Sdr::VersionService.statuses(druids: tracked_deposits.map(&:druid).uniq)
    tracked_deposits_by_outcome = tracked_deposits.group_by do |tracked_deposit|
      outcome(tracked_deposit, status: statuses[tracked_deposit.druid])
    end
    tracked_deposits_by_outcome.delete(:abandoned)&.each { |tracked_deposit| abandon(tracked_deposit) }
    complete_tracked_deposits = end_complete_group_deposits(tracked_deposits_by_outcome.fetch(:complete, []))
    report(complete_tracked_deposits:, in_flight_tracked_deposits: tracked_deposits_by_outcome.fetch(:in_flight, []))
  end

  # A Complete MID Item Deposit or Bulk Action Object Deposit counts toward its Multi-Item Deposit's or Bulk Action's
  # settling, rather than notifying, unless it has additional recipients (see TrackedDeposit#notified_users).
  # @return [Array<TrackedDeposit>] the other Complete Deposits
  def end_complete_group_deposits(tracked_deposits)
    group_deposits, others = tracked_deposits.partition { |tracked_deposit| tracked_deposit.notified_users.empty? }
    group_deposits.each(&:destroy!)
    others
  end

  # An abandoned MID Item Deposit was not deposited, so it is recorded as In Error, as a Deposit start failure is,
  # rather than counting as Complete toward its Multi-Item Deposit. An abandoned Bulk Action Object Deposit has
  # nowhere to record an error, so it no longer counts toward its Bulk Action's settling.
  def abandon(tracked_deposit)
    tracked_deposit.transaction do
      tracked_deposit.item_deposit_action&.update!(
        deposit_errors: [I18n.t('multi_item_deposit.deposit.errors.deposit_abandoned')]
      )
      tracked_deposit.destroy!
    end
  end

  # Notifies of Complete Deposits and of Deposits whose Processes went into error.
  def report(complete_tracked_deposits:, in_flight_tracked_deposits:)
    return if complete_tracked_deposits.empty? && in_flight_tracked_deposits.empty?

    druids = (complete_tracked_deposits + in_flight_tracked_deposits).map(&:druid)
    titles = Searchers::TitlesByDruid.call(druids:)
    complete_tracked_deposits.each do |tracked_deposit|
      notify_complete(tracked_deposit, title: titles[tracked_deposit.druid])
    end
    check_in_flight_process_errors(in_flight_tracked_deposits, titles:) if in_flight_tracked_deposits.any?
  end

  # A failure to get the Processes in error is retried by the next run.
  def check_in_flight_process_errors(in_flight_tracked_deposits, titles:)
    process_errors = Sdr::WorkflowService.process_errors(druids: in_flight_tracked_deposits.map(&:druid).uniq)
    in_flight_tracked_deposits.each do |tracked_deposit|
      check_process_errors(tracked_deposit, process_errors: process_errors.fetch(tracked_deposit.druid, []),
                                            title: titles[tracked_deposit.druid])
    end
  rescue Sdr::WorkflowService::Error => e
    Rails.logger.error(e.full_message)
    Honeybadger.notify(e)
  end

  # @return [Symbol] :complete, :abandoned (no longer in flight), or :in_flight
  def outcome(tracked_deposit, status:)
    return :abandoned if tracked_deposit.abandoned?(status) && !awaiting_open?(tracked_deposit, status:)
    return :complete if tracked_deposit.complete?(status)

    :in_flight
  end

  # A workflow (e.g., ocrWF) that will open the tracked version keeps it in flight, including while a Process in error
  # stops it from opening the version. If DSA can't say, the Deposit stays in flight, so the next run checks again.
  def awaiting_open?(tracked_deposit, status:)
    return false unless tracked_deposit.awaiting_open?(status)

    Sdr::WorkflowService.unfinished?(druid: tracked_deposit.druid, version: tracked_deposit.version)
  rescue StandardError => e
    Rails.logger.error(e.full_message)
    Honeybadger.notify(e, context: { druid: tracked_deposit.druid })
    true
  end

  # Tracking ends only once the user is notified, so a failure to notify is retried by the next run.
  def notify_complete(tracked_deposit, title:)
    DepositCompleteNotifier.with(druid: tracked_deposit.druid, version: tracked_deposit.version, title:,
                                 **tracked_deposit.depositor_params)
                           .deliver(tracked_deposit.notified_users, queue: :real_time)
    tracked_deposit.destroy!
  rescue StandardError => e
    Rails.logger.error(e.full_message)
    Honeybadger.notify(e, context: { druid: tracked_deposit.druid })
  end

  # A failure to notify is retried by the next run (see TrackedDeposit#process_errors_found!).
  def check_process_errors(tracked_deposit, process_errors:, title:)
    tracked_deposit.process_errors_found!(process_errors:, title:)
  rescue StandardError => e
    Rails.logger.error(e.full_message)
    Honeybadger.notify(e, context: { druid: tracked_deposit.druid })
  end

  # Settling is recorded before notifying, so that the email can tell whether the Multi-Item Deposit or Bulk Action
  # has unsettled since. If notifying fails, settling is undone, so the next run notifies.
  # @param settleable [Settleable]
  # @param notifier [Class] the Notifier of settling
  # @yield notifies of the new settling
  def settle(settleable, notifier:)
    settleable.record_settling!
    yield if settleable.newly_settled?
  rescue StandardError => e
    settleable.undo_settling!(notifier:)
    Rails.logger.error(e.full_message)
    Honeybadger.notify(e, context: { settleable: settleable.to_global_id.to_s })
  end

  def notify_multi_item_deposit_settled(multi_item_deposit_action)
    MultiItemDepositSettledNotifier.with(record: multi_item_deposit_action, name: multi_item_deposit_action.name,
                                         error_count: item_deposits_in_error_count(multi_item_deposit_action),
                                         item_deposit_count: multi_item_deposit_action.item_deposit_actions.count)
                                   .deliver(multi_item_deposit_action.notified_users, queue: :real_time)
  end

  # Only a Bulk Action with Bulk Action Object Deposits still tracked settles, and they are tracked until Complete,
  # so it settles only with errors: settling with every one Complete notifies nothing.
  def notify_bulk_action_object_deposits_settled(bulk_action)
    BulkActionObjectDepositsSettledNotifier.with(record: bulk_action, label: bulk_action.label,
                                                 error_count: bulk_action.tracked_deposits.in_error.count)
                                           .deliver(bulk_action.user, queue: :real_time)
  end

  # A MID Item Deposit is In Error if its deposit could not be started (a Deposit start failure, which has no Tracked
  # Deposit) or its Tracked Deposit is in error.
  # @return [Integer] the number of MID Item Deposits In Error
  def item_deposits_in_error_count(multi_item_deposit_action)
    multi_item_deposit_action.item_deposit_actions.with_deposit_errors.count +
      multi_item_deposit_action.tracked_deposits.in_error.count
  end
end
