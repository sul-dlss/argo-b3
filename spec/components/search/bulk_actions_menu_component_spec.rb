# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Search::BulkActionsMenuComponent, type: :component do
  let(:component) { described_class.new(search_form:) }
  let(:search_form) do
    ResultsSearchForm.new(query: 'maps', collection_druids: ['druid:bc123df4567'], page: 2, sort: 'title')
  end
  let(:user) { build_stubbed(:user) }

  before do
    allow(Current).to receive(:user).and_return(user)
  end

  it 'renders the sections of bulk actions that take druids, without the bulk action pages' do
    render_inline(component)

    expect(page).to have_button('Bulk actions')
    expect(page.all('h3').map(&:text))
      .to eq(['Perform actions', 'Register and deposit', 'Tags and reporting', 'Modify objects',
              'Manage structural metadata', 'Manage rights and administrative metadata',
              'Manage descriptive metadata'])
    expect(page).to have_no_link('Recent bulk actions')
    expect(page).to have_no_link('Bulk actions menu')
    expect(page).to have_link('Redeposit')
    expect(page).to have_link('Export tags')
  end

  it 'does not render bulk actions that take a CSV' do
    render_inline(component)

    expect(page).to have_no_link('Register items')
    expect(page).to have_no_link('Import tags')
    expect(page).to have_no_link('Manage embargo')
  end

  it 'links each bulk action to its form with the search, without its page and sort' do
    render_inline(component)

    link = page.find_link('Manage release')
    expect(link[:href]).to eq('/bulk_actions/manage_release/new?' \
                              'search%5Bcollection_druids%5D%5B%5D=druid%3Abc123df4567&search%5Bquery%5D=maps')
    expect(link['data-turbo-frame']).to eq('_top')
  end

  context 'with a workflow status search' do
    let(:search_form) { WorkflowGridSearchForm.new(query: 'maps') }

    it 'links each bulk action to its form with the search' do
      render_inline(component)

      expect(page).to have_link('Manage release', href: '/bulk_actions/manage_release/new?search%5Bquery%5D=maps')
    end
  end

  context 'when the user is not an admin' do
    it 'does not render bulk actions limited to admins' do
      render_inline(component)

      expect(page).to have_no_link('Decommission')
    end
  end

  context 'when the user is an admin' do
    let(:user) { build_stubbed(:user, :admin) }

    it 'renders bulk actions limited to admins that take druids' do
      render_inline(component)

      expect(page).to have_link('Decommission')
    end

    it 'does not render a section whose bulk actions all take a CSV' do
      render_inline(component)

      expect(page).to have_no_css('h3', text: 'Manage permissions')
      expect(page).to have_no_link('Import read unrestricted workgroups')
    end
  end

  context 'when the search is blank' do
    let(:search_form) { ResultsSearchForm.new(page: 2) }

    it 'does not render' do
      render_inline(component)

      expect(page).to have_no_button('Bulk actions')
    end
  end
end
