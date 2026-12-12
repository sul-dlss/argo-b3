# frozen_string_literal: true

# Controller for decommissioning an item from the object page's Decommission dropdown (see Sdr::DecommissionService).
class ObjectDecommissionsController < ApplicationController
  include SingleObjectDepositConcern

  def create # rubocop:disable Metrics/AbcSize
    authorize! to: :decommission?, with: AdminPolicy

    druid = params[:druid]
    decommission_form = DecommissionForm.new(DecommissionForm.params_from(params, required: true))
    return redirect_invalid_jira_ticket(druid) unless decommission_form.valid?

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

  def redirect_invalid_jira_ticket(druid)
    redirect_to object_path(druid), flash: { danger: t('decommission.errors.invalid_jira_ticket') },
                                    status: :see_other
  end

  def redirect_decommissioned(druid, decommissioned:)
    toast = decommissioned ? t('decommission.toasts.decommissioned') : t('decommission.toasts.already_decommissioned')
    redirect_to object_path(druid), flash: { toast: }, status: :see_other
  end
end
