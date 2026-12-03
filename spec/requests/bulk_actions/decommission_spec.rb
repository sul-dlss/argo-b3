# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Decommission bulk action' do
  let(:user) { create(:user, :admin) }
  let(:rendered_page) { Capybara.string(response.body) }
  let(:druids) { ['druid:pj757vx3102', 'druid:rt276nw8963'] }

  before { sign_in user }

  describe 'new' do
    it 'requires a JIRA ticket and confirms submitting' do
      get new_bulk_actions_decommission_path

      expect(rendered_page).to have_css('.alert-info', text: /governed by the SDR Graveyard APO/)
      expect(rendered_page.find('label', text: 'JIRA ticket')).to have_css('span.required')
      expect(rendered_page).to have_css('form[data-turbo-confirm="Decommission the selected items? ' \
                                        'This cannot be undone."]')
    end
  end

  describe 'create' do
    let(:form_params) do
      { source: 'druids', druid_list: druids.join("\n"), description: 'Retire items', jira_ticket: '123' }
    end

    it 'creates the bulk action and enqueues the job with the normalized ticket' do
      post bulk_actions_decommission_path, params: { bulk_actions_decommission: form_params }

      expect(response).to redirect_to(bulk_actions_path)
      expect(BulkAction.last.action_type).to eq('DECOMMISSION')
      expect(BulkActions::DecommissionJob).to have_been_enqueued
        .with(bulk_action: BulkAction.last, druids:, jira_ticket: 'SDRO-123')
    end

    context 'with an invalid ticket' do
      it 'renders the form with the error and does not create the bulk action' do
        post bulk_actions_decommission_path,
             params: { bulk_actions_decommission: form_params.merge(jira_ticket: 'ABC-1') }

        expect(response).to have_http_status(:unprocessable_content)
        expect(rendered_page).to have_invalid_feedback('JIRA ticket',
                                                       'Must be "SDRO-" followed by a number, e.g., "SDRO-123"')
        expect(BulkAction.count).to eq(0)
      end
    end

    context 'when the user is not an admin' do
      let(:user) { create(:user) }

      it 'does not create the bulk action' do
        post bulk_actions_decommission_path, params: { bulk_actions_decommission: form_params }

        expect(BulkAction.count).to eq(0)
      end
    end
  end
end
