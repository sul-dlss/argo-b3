# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Item search', :solr do
  let(:user) { create(:user, :reader) }

  before do
    create(:solr_item, title: 'Test map of the coast')
    sign_in(user)
  end

  context 'when requested from a turbo-frame' do
    it 'renders the items frame' do
      get search_items_path, params: { query: 'test' }, headers: { 'Turbo-Frame' => 'items-search' }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('turbo-frame id="items-search"')
      # The bulk actions menu's section headings (h3) come between the results heading and the first result.
      outline = heading_outline(response.body).drop_while { |level, _| level != 2 }
      expect(outline.first).to eq [2, 'Item, collection, and APO results (1 found)']
      expect(outline).to include [3, 'Perform actions'], [3, a_string_starting_with('1. Test map of the coast')]
    end

    it 'renders the bulk actions menu for the search' do
      get search_items_path, params: { query: 'test', page: 1 }, headers: { 'Turbo-Frame' => 'items-search' }

      rendered_page = Capybara.string(response.body)
      expect(rendered_page.all('nav button').map { |button| button.text.squish })
        .to eq(['Bulk actions', 'Sort by Relevance'])
      expect(rendered_page).to have_link('Reindex', href: '/bulk_actions/reindex/new?search%5Bquery%5D=test')
    end

    it 'does not render the bulk actions menu when the search has no results' do
      get search_items_path, params: { query: 'nothing matches' }, headers: { 'Turbo-Frame' => 'items-search' }

      expect(Capybara.string(response.body)).to have_no_button('Bulk actions')
    end

    it 'records the last search' do
      get search_items_path, params: { query: 'test' }, headers: { 'Turbo-Frame' => 'items-search' }

      expect(user.last_search).to have_attributes(total_results: 1)
      expect(user.last_search.search_form_attributes).to include('query' => 'test')
    end
  end

  context 'when the search is blank' do
    before do
      create(:last_search, user:)
    end

    it 'clears the last search' do
      get search_items_path, headers: { 'Turbo-Frame' => 'items-search' }

      expect(response).to have_http_status(:ok)
      expect(user.reload.last_search).to be_nil
      expect(Capybara.string(response.body)).to have_no_button('Bulk actions')
    end
  end

  context 'when not requested from a turbo-frame' do
    it 'redirects to the search page' do
      get search_items_path, params: { query: 'test', page: 2 }

      expect(response).to redirect_to(search_path(query: 'test', page: 2))
    end
  end

  context 'when not requested from a turbo-frame for the workflow grid' do
    it 'redirects to the workflow grid page' do
      get workflow_grid_items_path, params: { query: 'test' }

      expect(response).to redirect_to(workflow_grid_path(query: 'test'))
    end
  end
end
