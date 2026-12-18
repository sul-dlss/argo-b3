# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Flash alerts on pages that refresh themselves' do
  let(:user) { create(:user) }

  # Waits for the page to be morph refreshed by its own refresh timer.
  # The marker is not in the server-rendered page, so a morph removes it.
  def wait_for_refresh
    page.execute_script("document.body.dataset.refreshMarker = 'true'")
    expect(page).to have_no_css('body[data-refresh-marker]')
  end

  # Marks the alert's node, to show below that refreshes keep the node rather than replace it
  # (so screen readers don't announce it again).
  def mark_alert
    page.execute_script("document.querySelector('#flash-alerts .alert').alertMarker = true")
  end

  def alert_marked?
    page.evaluate_script("document.querySelector('#flash-alerts .alert')?.alertMarker === true")
  end

  before { sign_in(user) }

  context 'when on an object show page' do
    include_context 'with show page object client'

    let(:user) { create(:user, :admin) }
    let(:druid) { 'druid:bb123cd4567' }
    let(:apo_druid) { 'druid:cc123cd4578' }
    # Not editable, so editing redirects to the show page with an alert.
    let(:version_status) do
      instance_double(Dor::Services::Client::ObjectVersion::VersionStatus, assembling?: false, accessioning?: false,
                                                                           closed?: true, openable?: false,
                                                                           closeable?: false, open?: false,
                                                                           discardable?: false, version: 1,
                                                                           version_description: 'Initial version')
    end

    before do
      allow(Sdr::Repository).to receive_messages(
        find_solr: {
          Search::Fields::ID => druid,
          Search::Fields::OBJECT_TYPES => ['collection'],
          Search::Fields::TITLE => 'My collection',
          Search::Fields::APO_DRUID => [apo_druid],
          Search::Fields::APO_TITLE => ['My APO']
        },
        find: build(:collection_with_metadata, id: druid, admin_policy_id: apo_druid, title: 'My collection')
      )
      allow(Sdr::WorkflowService).to receive(:workflows_for).and_return([])
      allow(Searchers::CollectionItemCount).to receive(:call).and_return(0)
    end

    it 'keeps an alert across refreshes until a new alert, a visit to another page, or a reload' do
      visit edit_collection_path(druid)
      expect(page).to have_css('h1', text: 'My collection')
      expect(page).to have_css('#flash-alerts .alert-danger', text: 'This collection has an in-progress deposit.')
      mark_alert

      # Longer than the show page's refresh interval, several times over.
      3.times { wait_for_refresh }
      expect(page).to have_css('#flash-alerts .alert-danger', text: 'This collection has an in-progress deposit.',
                                                              count: 1)
      expect(alert_marked?).to be true

      # An action that redirects back with a new alert replaces the old one.
      page.execute_script("document.body.dataset.refreshMarker = 'true'")
      page.execute_script("Turbo.visit('#{edit_collection_path(druid)}')")
      expect(page).to have_no_css('body[data-refresh-marker]')
      expect(page).to have_css('#flash-alerts .alert-danger', text: 'This collection has an in-progress deposit.',
                                                              count: 1)
      expect(alert_marked?).to be false

      # Reloading clears it.
      page.refresh
      expect(page).to have_css('h1', text: 'My collection')
      expect(page).to have_no_css('#flash-alerts .alert')

      # Visiting another page clears it.
      visit edit_collection_path(druid)
      expect(page).to have_css('#flash-alerts .alert-danger', text: 'This collection has an in-progress deposit.')
      page.execute_script("Turbo.visit('#{bulk_actions_path}')")
      expect(page).to have_current_path(bulk_actions_path)
      expect(page).to have_no_css('#flash-alerts .alert')
    end
  end

  context 'when on a page that refreshes on a schedule' do
    let(:bulk_action) { create(:bulk_action, user:, action_type: 'export_cocina_json', description: 'My bulk action') }

    it 'keeps an alert placed after the page loaded (e.g., by a turbo stream) across refreshes' do
      visit bulk_action_path(bulk_action)
      expect(page).to have_css('h2', text: 'Processing')

      page.execute_script(<<~JS)
        document.getElementById('flash-alerts').innerHTML =
          '<div class="alert alert-danger" role="alert">Something failed.</div>'
      JS
      mark_alert

      3.times { wait_for_refresh }
      expect(page).to have_css('#flash-alerts .alert-danger', text: 'Something failed.', count: 1)
      expect(alert_marked?).to be true
    end
  end

  context 'when on the bulk actions list' do
    let!(:bulk_action) do
      create(:bulk_action, user:, action_type: 'export_cocina_json', description: 'My bulk action')
    end

    it 'keeps an alert from an action across refreshes' do
      visit bulk_actions_path
      expect(page).to have_text('My bulk action')

      # Clearing a bulk action that is still processing fails, redirecting back with an alert.
      page.execute_script(<<~JS)
        const form = document.createElement('form')
        form.method = 'post'
        form.action = '#{bulk_action_path(bulk_action)}'
        form.innerHTML = '<input type="hidden" name="_method" value="delete">'
        document.body.appendChild(form)
        form.requestSubmit()
      JS
      expect(page).to have_css('#flash-alerts .alert-danger', text: 'Bulk action could not be cleared.')
      mark_alert

      3.times { wait_for_refresh }
      expect(page).to have_css('#flash-alerts .alert-danger', text: 'Bulk action could not be cleared.', count: 1)
      expect(alert_marked?).to be true
    end
  end
end
