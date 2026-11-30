# frozen_string_literal: true

# Superclass of all Notifiers, one per kind of Notification.
# A Notifier's notifications render from i18n using the event's params (no stored HTML). Each Notifier defines
# in its `notification_methods`:
# - `title`: the Notification's title.
# - `text`: the toast's text, linking to the subject (`subject_link`).
# - `subject_label` and `subject_path`: the subject's link text and path, for the list of recent notifications.
#   Links to the subject use `notified_subject_path`, which marks them as coming from the Notification, so that a
#   recipient who can't view the subject is told what it was about (see ApplicationController#deny_access).
# A Notifier without a record identifies the user who started the work with depositor_id and depositor_name params.
# - `detail`: the detail or error summary shown below the title in the list of recent notifications, or nil.
# - `error?` (optional): whether the Notification reports an error.
#
# A Notifier that emails names the email switch covering its emails with `email_notifier_kind`, and skips the email
# when the recipient has turned that switch off with `unless: :email_turned_off?` (or a method that calls it).
class ApplicationNotifier < Noticed::Event
  # The param marking a link to a Notification's subject as coming from the Notification, whose id it holds.
  NOTIFICATION_PARAM = :notification

  # One of EmailOptOut::NOTIFIER_KINDS, for Notifiers that email.
  class_attribute :email_notifier_kind

  # Evaluated when the email is due, so turning the switch off cancels a pending delayed email, and turning it on
  # does not resend emails it skipped.
  # @return [Boolean] whether the recipient has turned off this Notifier's emails
  def email_turned_off?(notification)
    !notification.recipient.email_on?(email_notifier_kind)
  end

  notification_methods do
    # @return [Boolean] whether the Notification reports an error
    def error?
      false
    end

    # @return [Integer, nil] the id of the user who started the work the Notification is about; nil for a
    #   Notification made before Notifiers without a record had the param
    def depositor_id
      record ? record.user_id : params[:depositor_id]
    end

    # @return [Boolean] whether the recipient is the user who started the work, rather than an additional recipient
    def recipient_is_depositor?
      recipient_id == depositor_id
    end

    # @return [String] the subject's path, marked as reached from this Notification
    def notified_subject_path
      "#{subject_path}?#{{ NOTIFICATION_PARAM => id }.to_query}"
    end

    private

    # @return [String] the count with thousands delimiters
    def delimited(count)
      ActiveSupport::NumberHelper.number_to_delimited(count)
    end

    # @return [ActiveSupport::SafeBuffer] a link to the Notification's subject
    def subject_link(link_text)
      ActionController::Base.helpers.link_to(link_text, notified_subject_path,
                                             class: 'link-light text-decoration-underline')
    end
  end
end
