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

  # Sets @last_search_form and @total_results from the last search cookie.
  # Note that this deliberately does not assign @search_form: the last search is not the current
  # search, and conflating them would let a stale cookie silently override the current search.
  def set_from_last_search_cookie
    return if cookies.signed[:last_search].blank?

    form_params, @total_results = cookies.signed[:last_search]&.values_at('form', 'total_results')
    # Slicing drops attributes from cookies written by older versions of the form.
    @last_search_form = ResultsSearchForm.new(form_params.to_h.slice(*ResultsSearchForm.attribute_names))
  end
end
