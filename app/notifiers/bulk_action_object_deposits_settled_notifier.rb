# frozen_string_literal: true

# Notifies the user who ran a Bulk Action that deposits objects that its Bulk Action Object Deposits have settled with
# errors: every one is Complete or In Error, with at least one In Error. Settling with every one Complete notifies
# nothing. Delivered from PollTrackedDepositsJob.
#
# The email is sent 10 minutes later, unless cancelled or skipped as SettledNotifier describes.
class BulkActionObjectDepositsSettledNotifier < ApplicationNotifier
  include SettledNotifier

  EMAIL_WAIT = 10.minutes

  self.email_notifier_kind = 'bulk_action_object_deposits_settled_with_errors'

  # error_count is the number of Bulk Action Object Deposits In Error.
  required_params :label, :error_count

  deliver_by :turbo_toast, class: 'DeliveryMethods::TurboToast', queue: :real_time
  deliver_by :email, mailer: 'NotificationMailer', method: :bulk_action_object_deposits_settled,
                     wait: EMAIL_WAIT, unless: :email_cancelled?

  notification_methods do
    def title
      I18n.t('notifiers.bulk_action_object_deposits_settled.title')
    end

    def text
      subject_link(I18n.t('notifiers.bulk_action_object_deposits_settled.text',
                          label: params[:label], count: params[:error_count],
                          formatted_count: delimited(params[:error_count])),
                   subject_path)
    end

    def subject_label
      return params[:label] if record.description.blank?

      I18n.t('notifiers.bulk_action_object_deposits_settled.subject_label', label: params[:label],
                                                                            description: record.description)
    end

    def subject_path
      bulk_action_path(record)
    end

    def detail
      I18n.t('notifiers.bulk_action_object_deposits_settled.detail', count: params[:error_count],
                                                                     formatted_count: delimited(params[:error_count]))
    end

    def error?
      true
    end
  end
end
