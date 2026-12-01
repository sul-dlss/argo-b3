# frozen_string_literal: true

# Form for decommissioning an item from the object page's Decommission dropdown.
class DecommissionForm < ApplicationForm
  include JiraTicketFormConcern

  model_name_for :decommission

  # @param druid [String] the druid of the item
  # @param user_name [String] the sunetid of the user decommissioning the item
  # @return [Integer, nil] the version deposited; nil if the item was already decommissioned
  #   (see Sdr::DecommissionService#call)
  # @raise [Sdr::DecommissionService::Error] if the item can't be decommissioned or decommissioning fails
  def decommission!(druid:, user_name:)
    Sdr::DecommissionService.call(druid:, jira_ticket:, user_name:)
  end
end
