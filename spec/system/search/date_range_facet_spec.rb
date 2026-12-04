# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Date range dynamic facets', :solr do
  let!(:year_ago_item_doc) { create(:solr_item) }
  let!(:now_item_doc) { create(:solr_item, earliest_accessioned_date: Time.zone.now) }

  let(:from) { 2.years.ago }
  let(:to) { 6.months.ago }

  before do
    sign_in(create(:user, :reader))
  end

  it 'returns facets' do
    visit search_path(query: 'test')

    expect(page).to have_result_count(2)

    # First deposited date is a dynamic facet.
    find_facet_section('First deposited date').click
    expect(page).to have_facet_value('Today', count: 1, facet: 'First deposited date')
    expect(page).to have_facet_value('Last 7 days', count: 1, facet: 'First deposited date')
    expect(page).to have_facet_value('Last 30 days', count: 1, facet: 'First deposited date')
    expect(page).to have_facet_value('Year to date', count: 1, facet: 'First deposited date')
    expect(page).to have_facet_value('All', count: 2, facet: 'First deposited date')

    within(find_facet_section('First deposited date')) do
      # A value not in YYYY-MM-DD format stops Filter.
      fill_in 'From (YYYY-MM-DD)', with: from.strftime('%m/%d/%Y')
      click_button 'Filter'
      expect(page).to have_field('From (YYYY-MM-DD)', valid: false)

      fill_in 'From (YYYY-MM-DD)', with: from.strftime('%Y-%m-%d')
      fill_in 'To (YYYY-MM-DD)', with: to.strftime('%Y-%m-%d')
      click_button 'Filter'
    end

    expect(page).to have_result_count(1)
    expect(page).to have_item_result(year_ago_item_doc)
    expect(page).not_to have_item_result(now_item_doc, wait: 0)

    expect(page).to have_current_filter('Earliest accessioned date from', from.strftime('%Y-%m-%d'))
    expect(page).to have_current_filter('Earliest accessioned date to', to.strftime('%Y-%m-%d'))
    expect(page).to have_facet('First deposited date', expanded: true)

    find_current_filter('Earliest accessioned date from', from.strftime('%Y-%m-%d')).click
    within(find_current_filters_section) do
      click_link('Remove Earliest accessioned date to')
    end
    expect(page).to have_result_count(2)
  end

  context 'with an object deposited in the evening, Pacific time' do
    # 9pm Pacific on 2026-01-01, which is 2026-01-02 in UTC.
    let!(:evening_item_doc) { create(:solr_item, earliest_accessioned_date: Time.zone.parse('2026-01-02T05:00:00Z')) }

    it 'filters by Pacific days, both included' do
      visit search_path(query: 'test')

      find_facet_section('First deposited date').click
      within(find_facet_section('First deposited date')) do
        fill_in 'From (YYYY-MM-DD)', with: '2026-01-01'
        fill_in 'To (YYYY-MM-DD)', with: '2026-01-01'
        click_button 'Filter'
      end

      expect(page).to have_result_count(1)
      expect(page).to have_item_result(evening_item_doc)
    end
  end
end
