# frozen_string_literal: true

module Show
  # Component for the JIRA ticket field of the Decommission dropdown (see Show::DecommissionDropdownComponent).
  # When the ticket is invalid, ObjectDecommissionsController replaces the field (by its ID) with one showing the
  # error, which the dropdown-form Stimulus controller reopens the dropdown to and focuses.
  class DecommissionJiraTicketFieldComponent < ApplicationComponent
    ID = 'decommission-jira-ticket'

    # @param form [ActionView::Helpers::FormBuilder] for a DecommissionForm
    def initialize(form:)
      @form = form
      super()
    end

    attr_reader :form

    # Only a field with an error is an invalid field target, so that rendering it reopens the dropdown.
    def container_data
      form.object.errors[:jira_ticket].present? ? { dropdown_form_target: 'invalidField' } : {}
    end
  end
end
