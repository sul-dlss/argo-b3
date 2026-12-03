# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Decommission an item from its page' do
  include_context 'with show page object client'

  let(:druid) { 'druid:bb123cd4567' }
  let(:apo_druid) { 'druid:cc123cd4578' }
  let(:version_status) do
    instance_double(Dor::Services::Client::ObjectVersion::VersionStatus, assembling?: false, accessioning?: false,
                                                                         closed?: true, open?: false, openable?: true,
                                                                         closeable?: false, discardable?: false,
                                                                         version: 2,
                                                                         version_description: 'Fixed the title')
  end
  let(:toggle) { find('button.dropdown-toggle', text: 'Decommission') }
  let(:menu) { find('.decommission-dropdown-menu', visible: :all) }

  before do
    allow(Sdr::Repository).to receive_messages(
      find_solr: {
        Search::Fields::ID => druid,
        Search::Fields::OBJECT_TYPES => ['item'],
        Search::Fields::TITLE => 'Old maps',
        Search::Fields::APO_DRUID => [apo_druid],
        Search::Fields::APO_TITLE => ['My APO'],
        Search::Fields::CONTENT_TYPES => ['map']
      },
      find: build(:dro_with_metadata, id: druid, admin_policy_id: apo_druid, title: 'Old maps')
    )
    allow(Sdr::WorkflowService).to receive(:workflows_for).and_return([])
    allow(Sdr::DecommissionService).to receive(:call).and_return(true)

    sign_in(create(:user, :admin))
  end

  it 'shows an invalid ticket as an error under the field, then decommissions with a valid one' do
    visit "/objects/#{druid}"
    expect(page).to have_css('h1', text: 'Old maps')

    toggle.click
    fill_in 'JIRA ticket', with: 'ABC-1'
    click_and_accept_confirm(/\ADecommission Old maps\?/, menu.find_button('Decommission'))

    # The dropdown reopens with the error under the field, which has focus; no alert is shown.
    expect(page).to have_invalid_feedback('JIRA ticket', 'Must be "SDRO-" followed by a number, e.g., "SDRO-123"')
    expect(menu).to match_selector('.show')
    expect(toggle).to match_selector('[aria-expanded="true"]')
    expect(page).to have_field('JIRA ticket', with: 'ABC-1', focused: true)
    expect(page).to have_css('.invalid-feedback[role="alert"]')
    expect(page).to have_no_css('.alert-danger')
    expect(Sdr::DecommissionService).not_to have_received(:call)

    # Cancel clears the error, so the dropdown reopens as the page loaded it.
    menu.click_button('Cancel')
    expect(toggle).to match_selector('[aria-expanded="false"]')
    expect(page).to have_no_css('.invalid-feedback', visible: :all)
    toggle.click
    expect(page).to have_field('JIRA ticket', with: '')

    fill_in 'JIRA ticket', with: 'ABC-1'
    click_and_accept_confirm(/\ADecommission Old maps\?/, menu.find_button('Decommission'))
    expect(page).to have_invalid_feedback('JIRA ticket', 'Must be "SDRO-" followed by a number, e.g., "SDRO-123"')

    fill_in 'JIRA ticket', with: '123'
    click_and_accept_confirm(/\ADecommission Old maps\?/, menu.find_button('Decommission'))

    expect(page).to have_toast('Item decommissioned. Accessioning started.')
    expect(Sdr::DecommissionService).to have_received(:call).with(druid:, jira_ticket: 'SDRO-123', user_name: anything)
  end
end
