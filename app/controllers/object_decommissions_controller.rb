# frozen_string_literal: true

# Controller for decommissioning an item from the object page's Decommission dropdown (see Sdr::DecommissionService).
class ObjectDecommissionsController < ApplicationController
  include SingleObjectDepositConcern

  def create # rubocop:disable Metrics/AbcSize
    authorize! to: :decommission?, with: AdminPolicy

    druid = params[:druid]
    decommission_form = DecommissionForm.new(DecommissionForm.params_from(params))
    return render_invalid_jira_ticket(decommission_form) unless decommission_form.valid?

    version = decommission_form.decommission!(druid:, user_name: current_user.sunetid)
    # Decommissioning asks for no version description, so it offers no additional recipients.
    track_single_object_deposit!(druid:, version:) if version
    redirect_decommissioned(druid, decommissioned: version.present?)
  rescue Sdr::DecommissionService::CannotDecommissionError => e
    redirect_to object_path(druid), flash: { warning: e.message }, status: :see_other
  rescue Sdr::Repository::Error => e
    Rails.logger.error(e.full_message)
    Honeybadger.notify(e, context: { druid: })
    redirect_to object_path(druid), flash: { danger: t('decommission.errors.failed') }, status: :see_other
  end

  private

  # Shows the error under the dropdown's field, rather than as an alert at the top of the page. A turbo stream
  # replaces just the field, since re-rendering the object page for a morph is costly (many DSA requests).
  def render_invalid_jira_ticket(decommission_form)
    @decommission_form = decommission_form
    render :create, formats: :turbo_stream, status: :unprocessable_content
  end

  def redirect_decommissioned(druid, decommissioned:)
    toast = decommissioned ? t('decommission.toasts.decommissioned') : t('decommission.toasts.already_decommissioned')
    redirect_to object_path(druid), flash: { toast: }, status: :see_other
  end
end
