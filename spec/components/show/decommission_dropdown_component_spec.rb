# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Show::DecommissionDropdownComponent, type: :component do
  subject(:component) { described_class.new(druid:, title: 'Old maps', apo_druid:, object_status_presenter:) }

  let(:druid) { 'druid:bc123df4567' }
  let(:apo_druid) { 'druid:hv992ry2431' }
  let(:object_status_presenter) { instance_double(ObjectStatusPresenter, status:) }
  let(:status) { :deposited }

  it 'renders a Decommission toggle for a confirmed form that takes the JIRA ticket' do
    render_inline(component)

    expect(page).to have_button('Decommission', class: 'dropdown-toggle', disabled: false)
    form = page.find(".dropdown-menu form[action='/objects/#{druid}/decommission'][method='post']")
    expect(form['data-turbo-confirm']).to eq('Decommission Old maps? It will be made dark, removed from its ' \
                                             'collections and releases, emptied of files, and governed by the SDR ' \
                                             'Graveyard APO. This cannot be undone.')
    expect(form).to have_field('JIRA ticket')
    expect(form).to have_css('input[name="decommission[jira_ticket]"][required]')
    expect(page.all('.dropdown-menu button').map { it.text.strip }).to eq(%w[Cancel Decommission])
    expect(page).to have_no_text('can be decommissioned')
  end

  context 'when the item has a draft' do
    let(:status) { :draft }

    it 'renders a disabled toggle with the reason' do
      render_inline(component)

      expect(page).to have_button('Decommission', class: 'dropdown-toggle', disabled: true)
      expect(page).to have_text('Only a deposited item without a draft or an active workflow can be decommissioned.')
    end
  end

  context 'when the item is already decommissioned' do
    let(:apo_druid) { Settings.graveyard_apo_druid }

    it 'renders a disabled toggle with the reason' do
      render_inline(component)

      expect(page).to have_button('Decommission', class: 'dropdown-toggle', disabled: true)
      expect(page).to have_text('This item has already been decommissioned.')
      expect(page).to have_no_text('can be decommissioned')
    end
  end
end
