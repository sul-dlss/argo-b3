# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Show::DecommissionJiraTicketFieldComponent, type: :component do
  subject(:component) { described_class.new(form:) }

  let(:form) { ActionView::Helpers::FormBuilder.new(:decommission, decommission_form, vc_test_view_context, {}) }
  let(:decommission_form) { DecommissionForm.new(jira_ticket:) }

  context 'with a valid ticket' do
    let(:jira_ticket) { 'SDRO-123' }

    it 'renders the field without an error, so it is not an invalid field target' do
      decommission_form.validate
      render_inline(component)

      expect(page).to have_css('#decommission-jira-ticket:not([data-dropdown-form-target])')
      expect(page).to have_field('JIRA ticket', with: 'SDRO-123')
      expect(page).to have_no_css('.invalid-feedback')
    end
  end

  context 'with an invalid ticket' do
    let(:jira_ticket) { 'ABC-1' }

    it 'renders the field with the error as an alert, as an invalid field target' do
      decommission_form.validate
      render_inline(component)

      expect(page).to have_css('#decommission-jira-ticket[data-dropdown-form-target="invalidField"]')
      expect(page).to have_invalid_feedback('JIRA ticket', 'Must be "SDRO-" followed by a number, e.g., "SDRO-123"')
      expect(page).to have_css('.invalid-feedback[role="alert"]')
    end
  end
end
