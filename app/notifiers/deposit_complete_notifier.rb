# frozen_string_literal: true

# Notifies the depositing user and the additional recipients that a Single-Object Deposit is Complete. It has no
# record; the object is identified by the druid and version in its params. Delivered from PollTrackedDepositsJob.
#
# Only the additional recipients are emailed, immediately, unless they have turned off Deposit complete emails.
class DepositCompleteNotifier < ApplicationNotifier
  self.email_notifier_kind = 'deposit_complete'

  # title is the object's title when the Deposit completed; depositor_id and depositor_name identify the depositing
  # user (see TrackedDeposit#depositor_params).
  required_params :druid, :version, :title, :depositor_id, :depositor_name

  deliver_by :turbo_toast, class: 'DeliveryMethods::TurboToast', queue: :real_time
  deliver_by :email, mailer: 'NotificationMailer', method: :deposit_complete, unless: :skip_email?

  # @return [Boolean] whether the email should not be sent
  def skip_email?(notification)
    notification.recipient_is_depositor? || email_turned_off?(notification)
  end

  notification_methods do
    def title
      I18n.t('notifiers.deposit_complete.title')
    end

    def text
      subject_link(I18n.t('notifiers.deposit_complete.text', label: subject_label, version: params[:version]))
    end

    def subject_label
      I18n.t('notifiers.deposit_complete.subject_label', title: params[:title],
                                                         bare_druid: DruidSupport.bare_druid_from(params[:druid]))
    end

    def subject_path
      object_path(params[:druid])
    end

    def detail
      I18n.t('notifiers.deposit_complete.detail', version: params[:version])
    end
  end
end
