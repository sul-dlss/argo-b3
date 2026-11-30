# frozen_string_literal: true

# For a Notifier of a Settleable record settling (e.g., a Multi-Item Deposit or a Bulk Action's Bulk Action Object
# Deposits). Its email is cancelled if the record has unsettled since the Notification (an errored Process or staging
# was retried), even if it has settled again, since its next settling notifies afresh. Once an email has gone out,
# the record records it, and settling no longer notifies. The email is also skipped when the recipient has turned it
# off; that still counts as the email having gone out, so the recipient isn't notified again on each retry.
#
#   deliver_by :email, mailer: 'NotificationMailer', method: ..., wait: ..., unless: :email_cancelled?
module SettledNotifier
  extend ActiveSupport::Concern

  # Evaluated when the email is due.
  # @return [Boolean] whether the email is not sent
  def email_cancelled?(notification)
    return true if unsettled_since_notification?

    record.update!(settled_email_sent_at: Time.current) if record.settled_email_sent_at.nil?
    email_turned_off?(notification)
  end

  private

  # Settling again records a later settled_at.
  def unsettled_since_notification?
    record.settled_at.nil? || record.settled_at.after?(created_at)
  end
end
