# frozen_string_literal: true

# Emails Notifications to their recipients. Delivered by the Notifiers' `deliver_by :email`, which passes the
# Notification, its record, and its recipient, along with the Notifier's params, as the mailer's params. Links to
# the Notification's subject are marked as coming from the Notification (see ApplicationNotifier).
class NotificationMailer < ApplicationMailer
  # The most errors (or objects with errors) listed in an email; the rest are in the File Check report, linked from
  # the Multi-Item Deposit, or are found by searching for objects with errors.
  MAX_LISTED_ERRORS = 100

  def multi_item_deposit_file_check_finished
    set_multi_item_deposit
    @with_errors = params[:error_count].positive?
    @errors = @with_errors ? listed_file_check_errors : []
    @unlisted_error_count = @with_errors ? file_check_error_count - @errors.size : 0

    mail to: params[:recipient].email_address, subject: file_check_finished_subject
  end

  def multi_item_deposit_settled
    set_multi_item_deposit
    @error_count = params[:error_count]
    @item_deposit_count = params[:item_deposit_count]
    @depositor_name = @multi_item_deposit_action.user.name unless params[:notification].recipient_is_depositor?

    mail to: params[:recipient].email_address, subject: settled_subject
  end

  def bulk_action_object_deposits_settled
    set_bulk_action
    # Counted when sent, as are the listed druids, since an errored deposit may have ended since settling (e.g., the
    # draft was discarded).
    @error_count = bulk_action_deposits_in_error.count
    @listed_druids = bulk_action_deposits_in_error.order(:druid).limit(MAX_LISTED_ERRORS).pluck(:druid)
    @unlisted_count = @error_count - @listed_druids.size

    mail to: params[:recipient].email_address, subject: bulk_action_object_deposits_settled_subject
  end

  def deposit_failed
    set_deposit
    # The body adds its own period.
    @error_summary = params[:error_summary].delete_suffix('.')
    @depositor_name = params[:depositor_name] unless params[:notification].recipient_is_depositor?

    mail to: params[:recipient].email_address, subject: "SDR deposit error: “#{@title}”"
  end

  # Sent only to additional recipients.
  def deposit_complete
    set_deposit
    @version = params[:version]
    @depositor_name = params[:depositor_name]

    mail to: params[:recipient].email_address, subject: "SDR deposit complete: “#{@title}”"
  end

  private

  def set_deposit
    @bare_druid = DruidSupport.bare_druid_from(params[:druid])
    @title = params[:title]
    @url = object_url(params[:druid], **notification_marker)
  end

  def set_multi_item_deposit
    @multi_item_deposit_action = params[:record]
    @url = multi_item_deposit_action_url(@multi_item_deposit_action, **notification_marker)
    @deposit_label = deposit_label
  end

  def set_bulk_action
    @bulk_action = params[:record]
    @url = bulk_action_url(@bulk_action, **notification_marker)
    @bulk_action_label = bulk_action_label
  end

  # @return [Hash] the param marking a link as coming from the Notification
  def notification_marker
    { ApplicationNotifier::NOTIFICATION_PARAM => params[:notification].id }
  end

  def settled_subject
    outcome = @error_count.positive? ? 'completed with errors' : 'complete'
    "#{description_prefix}SDR multi-item deposit #{@multi_item_deposit_action.id} #{outcome}"
  end

  def file_check_finished_subject
    outcome = @with_errors ? 'errors' : 'complete'
    "#{description_prefix}SDR multi-item deposit #{@multi_item_deposit_action.id} file check #{outcome}"
  end

  # @return [Array<String>] the first MAX_LISTED_ERRORS File Check errors, each preceded by its druid
  def listed_file_check_errors
    # Each MID Item Deposit with errors has at least one, so no more than MAX_LISTED_ERRORS of them are needed.
    item_deposit_actions_with_errors.order(:manifest_line_number).limit(MAX_LISTED_ERRORS)
                                    .flat_map do |item_deposit_action|
      druid = DruidSupport.bare_druid_from(item_deposit_action.druid)
      item_deposit_action.structure_errors.map { |message| "#{druid}: #{message}" }
    end.first(MAX_LISTED_ERRORS)
  end

  # @return [Integer] the number of File Check errors of all MID Item Deposits
  def file_check_error_count
    item_deposit_actions_with_errors.sum(
      Arel.sql('jsonb_array_length(structural_csv_errors) + jsonb_array_length(content_type_structure_errors)')
    )
  end

  def item_deposit_actions_with_errors
    @multi_item_deposit_action.item_deposit_actions.with_structure_errors
  end

  # @return [String] the Multi-Item Deposit's number, followed by its description in parentheses if it has one
  def deposit_label
    label = "SDR multi-item deposit #{@multi_item_deposit_action.id}"
    description = @multi_item_deposit_action.description
    description.present? ? "#{label} (#{description})" : label
  end

  # @return [String] the Bulk Action's label, followed by its description if it has one
  def bulk_action_label
    [@bulk_action.label, @bulk_action.description.presence].compact.join(': ')
  end

  def bulk_action_object_deposits_settled_subject
    prefix = @bulk_action.description.present? ? "#{@bulk_action.description} " : ''
    "#{prefix}SDR bulk action #{@bulk_action.id} object deposits finished with errors"
  end

  def bulk_action_deposits_in_error
    @bulk_action.tracked_deposits.in_error
  end

  # @return [String] the Multi-Item Deposit's description and a space, or nothing if it has no description
  def description_prefix
    description = @multi_item_deposit_action.description
    description.present? ? "#{description} " : ''
  end
end
