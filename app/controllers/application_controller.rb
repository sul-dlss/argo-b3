# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include Authentication

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # Adds an after_action callback to verify that `authorize!` has been called.
  # See https://actionpolicy.evilmartians.io/#/rails?id=verify_authorized-hooks for how to skip.
  verify_authorized

  rescue_from ActionPolicy::Unauthorized, with: :deny_access
  rescue_from ActiveSupport::MessageVerifier::InvalidSignature, with: :forbidden_access

  private

  # Adding files (e.g., "Register and add files") opens managing files on its first step.
  def manage_files_first_step_path(druid)
    edit_content_path(druid, open_on: Contents::ManageFilesFlow::OPEN_ON_FIRST)
  end

  # A user who followed a link from a Notification (e.g., as an additional recipient) is told what it was about.
  def deny_access
    notification = notification_followed
    flash[:danger] = if notification
                       I18n.t('errors.not_authorized_notified', subject: notification.subject_label)
                     else
                       helpers.t('errors.not_authorized')
                     end
    redirect_to main_app.root_path
  end

  # @return [Noticed::Notification, nil] the current user's Notification whose link was followed, if any
  def notification_followed
    notification_id = params[ApplicationNotifier::NOTIFICATION_PARAM]
    return if notification_id.blank? || current_user.nil?

    current_user.notifications.find_by(id: notification_id)
  end

  def forbidden_access
    render plain: 'Forbidden', status: :forbidden
  end

  # Sets @last_search, @last_search_form and @total_results from the user's last search.
  # Note that this deliberately does not assign @search_form: the last search is not the current
  # search, and conflating them would let a stale last search silently override the current search.
  def set_from_last_search
    @last_search = current_user&.last_search
    return if @last_search.nil?

    @last_search_form = @last_search.to_search_form
    @total_results = @last_search.total_results
  end

  # Sets @source_search_form (see #source_search_form), with its @total_results, to show on a form.
  def set_source_search
    @source_search_form = source_search_form
    return if @source_search_form.blank?

    @total_results = Searchers::ItemCount.call(search_form: @source_search_form, user_scope: current_user_scope)
  end

  # The search that a bulk action or report form's "From last search" option runs on.
  # The form carries the search in hidden fields (the search param), so that submitting runs on the search the form
  # showed, even if the user has since searched again in another tab. The search param is given by a search page's
  # "Bulk actions" menu (its search, without its page) and by the form when submitted. Otherwise (e.g., opening the
  # form from the header's menu) it is the user's last search, which records the page it was on.
  # @return [ResultsSearchForm, nil]
  def source_search_form
    if params[:search].present?
      ResultsSearchForm.new(**ResultsSearchForm.params_from(params[:search]))
    else
      current_user.last_search&.to_search_form&.without(:page)
    end
  end
end
