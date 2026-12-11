# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Dismissing the impersonation alert' do
  let(:admin_user) { create(:user, groups: [AuthenticationHelpers::ADMIN_GROUP]) }

  before do
    sign_in(admin_user)
  end

  it 'removes the alert, which stays gone when the page refreshes in place' do
    visit admin_impersonate_path
    check 'sdr:map-staff'
    click_button 'Impersonate'

    within('#flash-alerts') do
      expect(page).to have_css('.alert-success', text: 'You are now impersonating the selected workgroups.')
      find('button[aria-label="Close"]').click
    end
    expect(page).to have_no_css('#flash-alerts .alert')
    expect(page).to have_text('Impersonating workgroup(s):')

    # A morph refresh of the page. The marker is not in the server-rendered page, so the refresh removes it.
    page.execute_script("document.body.dataset.refreshMarker = 'true'")
    page.execute_script("Turbo.visit(window.location.href, { action: 'replace' })")
    expect(page).to have_no_css('body[data-refresh-marker]')
    expect(page).to have_no_css('#flash-alerts .alert')
  end

  it 'does not make the stopped impersonating alert dismissible' do
    visit admin_impersonate_path
    check 'sdr:map-staff'
    click_button 'Impersonate'
    click_and_accept_confirm('Stop impersonating?', find_link('Stop impersonating'))

    expect(page).to have_css('#flash-alerts .alert-success', text: 'You have stopped impersonating.')
    expect(page).to have_no_css('#flash-alerts .btn-close')
  end
end
