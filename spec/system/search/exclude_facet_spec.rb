# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Exclude facets', :solr do
  let!(:dark_item_doc) { create(:solr_item) }
  let!(:world_item_doc) { create(:solr_item, access_rights: 'world') }

  before do
    create_list(:solr_item, 3)
    sign_in(create(:user, :reader))
  end

  it 'returns facets' do
    visit search_path(query: 'test')

    expect(page).to have_result_count(5)
    expect(page).to have_item_result(world_item_doc)
    expect(page).to have_item_result(dark_item_doc)

    # Access rights is a non-lazy exclude facet.
    find_facet_section('Access rights').click
    expect(page).to have_facet_value('dark', count: 4, facet: 'Access rights')
    expect(page).to have_facet_value('world', count: 1, facet: 'Access rights')

    # Select a facet.
    within(find_facet_section('Access rights')) do
      click_link('Exclude world')
    end

    expect(page).to have_result_count(4)
    expect(page).to have_item_result(dark_item_doc)
    expect(page).not_to have_item_result(world_item_doc, wait: 0)

    expect(page).to have_facet('Access rights', expanded: true)
    expect(page).to have_excluded_facet_value('world', facet: 'Access rights')

    expect(page).to have_current_filter('Access rights exclude', 'world')
    find_current_filter('Access rights exclude', 'world').click_link('Remove')

    expect(page).to have_result_count(5)
  end

  context 'with a checkbox facet' do
    let!(:french_item_doc) { create(:solr_item, languages: ['French']) }

    it 'excludes and switches values' do
      visit search_path(query: 'test')

      expect(page).to have_result_count(6)
      find_facet_section('Language').click
      expect(page).to have_facet_value('English', count: 5, facet: 'Language')

      within(find_facet_section('Language')) { click_link('Exclude English') }

      expect(page).to have_result_count(1)
      expect(page).to have_item_result(french_item_doc)
      expect(page).to have_excluded_facet_value('English', facet: 'Language')
      expect(page).to have_current_filter('Language exclude', 'English')

      # Checking an excluded value stops excluding it.
      within(find_facet_section('Language')) { check('English') }

      expect(page).to have_result_count(5)
      expect(page).to have_current_filter('Language', 'English')
      expect(page).not_to have_current_filter('Language exclude', 'English', wait: 0)
      expect(page).to have_field('English', checked: true, focused: true)

      # Excluding a selected value deselects it.
      within(find_facet_section('Language')) { click_link('Exclude English') }

      expect(page).to have_result_count(1)
      expect(page).to have_excluded_facet_value('English', facet: 'Language')
      expect(page).not_to have_current_filter('Language', 'English', wait: 0)
    end
  end

  context 'with a composite facet' do
    let!(:maps_item_doc) { create(:solr_item, collection_titles: ['Maps of Africa']) }

    it 'excludes the value and labels the current filter with its title' do
      visit search_path(query: 'test')

      expect(page).to have_result_count(6)
      find_facet_section('Collection').click
      within(find_facet_section('Collection')) { click_link('Exclude Maps of Africa') }

      expect(page).to have_result_count(5)
      expect(page).not_to have_item_result(maps_item_doc, wait: 0)
      expect(page).to have_current_filter('Collection exclude', 'Maps of Africa')
    end
  end

  context 'with a "No value" value' do
    let!(:no_topic_item_doc) { create(:solr_item, topics: []) }

    it 'excludes objects without a value' do
      visit search_path(query: 'test')

      expect(page).to have_result_count(6)
      find_facet_section('Topic').click
      within(find_facet_section('Topic')) { click_link('Exclude No value') }

      expect(page).to have_result_count(5)
      expect(page).not_to have_item_result(no_topic_item_doc, wait: 0)
      expect(page).to have_current_filter('Topic exclude', 'No value')
    end
  end

  context 'with a lazy facet' do
    let!(:ticket_item_doc) { create(:solr_item, tickets: ['SDRO-123']) }

    it 'excludes the value' do
      visit search_path(query: 'test')

      expect(page).to have_result_count(6)
      find_facet_section('Ticket').click
      within(find_facet_section('Ticket')) { click_link('Exclude SDRO-123') }

      expect(page).to have_result_count(5)
      expect(page).not_to have_item_result(ticket_item_doc, wait: 0)
      expect(page).to have_current_filter('Ticket exclude', 'SDRO-123')
    end
  end

  context 'with the Year facet' do
    let!(:year_item_doc) { create(:solr_item, dates: ['1999']) }

    it 'excludes the year' do
      visit search_path(query: 'test')

      expect(page).to have_result_count(6)
      find_facet_section('Year').click
      within(find_facet_section('Year')) { click_link('Exclude 1999') }

      expect(page).to have_result_count(5)
      expect(page).not_to have_item_result(year_item_doc, wait: 0)
      expect(page).to have_current_filter('Year exclude', '1999')
    end
  end
end
