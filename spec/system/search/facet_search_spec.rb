# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Facet search', :solr do
  before do
    create(:solr_item, :with_tags)
    create(:solr_collection, :with_tags, tags: ['Tag 1'])
    sign_in(create(:user, :reader))
  end

  it 'searches facets' do
    visit search_path(query: 'test')

    expect(page).to have_result_count(2)

    find_facet_section('Tag').click
    expect(page).to have_facet_value('Tag 1', count: 2, facet: 'Tag')
    expect(page).to have_facet_value('Tag 2', count: 1, facet: 'Tag')

    fill_in('Search tag', with: 'Tag 2')

    within(first('.list-group-item')) do
      expect(page).to have_css('.facet-label', text: 'Tag 2')
      expect(page).to have_css('.facet-count', text: '1')
    end
    expect(page).to have_css('.list-group-item .facet-label', text: 'Tag 2 : Tag 2a')

    find('.list-group-item', text: 'Tag 2 : Tag 2a').click

    expect(page).to have_result_count(1)
    expect(page).to have_current_filter('Tag', 'Tag 2 : Tag 2a')
  end

  it 'closes the suggestions without picking one when tabbing out of the box' do
    visit search_path(query: 'test')
    expect(page).to have_result_count(2)

    find_facet_section('Tag').click
    fill_in('Search tag', with: 'Tag 2')
    expect(page).to have_css('.list-group-item[role="option"]', count: 2)

    find_field('Search tag').send_keys(:down)
    expect(page).to have_css('.list-group-item[aria-selected="true"]', text: 'Tag 2')
    find_field('Search tag').send_keys(:tab)

    expect(page).to have_no_css('.list-group-item[role="option"]')
    expect(page).to have_field('Search tag', with: 'Tag 2')
    expect(page).to have_no_field('Search tag', focused: true)
    expect(page).to have_result_count(2)
    expect(page).not_to have_current_filter('Tag')
    expect(page).to have_current_path(search_path(query: 'test'))
  end

  it 'clears the box, returns focus to it, and announces the value after picking a suggestion by click' do
    visit search_path(query: 'test')
    expect(page).to have_result_count(2)

    find_facet_section('Tag').click
    fill_in('Search tag', with: 'Tag 2 :')
    find('.list-group-item', text: 'Tag 2 : Tag 2a').click

    expect(page).to have_current_filter('Tag', 'Tag 2 : Tag 2a')
    expect(page).to have_field('Search tag', with: '', focused: true)
    expect(page).to have_css('#page-status[role="status"]', visible: :all, exact_text: 'Tag 2 : Tag 2a selected')
  end

  it 'clears the box, returns focus to it, and announces the value after picking a suggestion with Enter' do
    visit search_path(query: 'test')
    expect(page).to have_result_count(2)

    find_facet_section('Tag').click
    fill_in('Search tag', with: 'Tag 2 :')
    expect(page).to have_css('.list-group-item[role="option"]', count: 1)
    find_field('Search tag').send_keys(:down, :enter)

    expect(page).to have_current_filter('Tag', 'Tag 2 : Tag 2a')
    expect(page).to have_field('Search tag', with: '', focused: true)
    expect(page).to have_css('#page-status[role="status"]', visible: :all, exact_text: 'Tag 2 : Tag 2a selected')
  end

  it 'tells screen readers what the box does, how many suggestions there are, and each one\'s count' do
    visit search_path(query: 'test')
    expect(page).to have_result_count(2)

    find_facet_section('Tag').click
    expect(accessibility_node('#tags-facet-search'))
      .to include(role: 'combobox', name: 'Search tag', description: 'Choosing a suggestion updates the results.',
                  properties: include(expanded: false))

    fill_in('Search tag', with: 'Tag')
    expect(page).to have_css('.list-group-item[role="option"]', count: 3)
    expect(page).to have_css('#tags-facet-search-results-status', visible: :all, exact_text: '3 suggestions')
    expect(accessibility_node('#tags-facet-search')).to include(properties: include(expanded: true))
    expect(accessibility_node('#tags-facet-search-results'))
      .to include(role: 'listbox', child_roles: %w[option option option])
    expect(accessibility_node('.list-group-item[data-autocomplete-value="Tag 1"]'))
      .to include(role: 'option', name: 'Tag 1, 2 results')
    expect(accessibility_node('.list-group-item[data-autocomplete-value="Tag 2"]'))
      .to include(role: 'option', name: 'Tag 2, 1 result')

    fill_in('Search tag', with: 'Tag 2 :')
    expect(page).to have_css('.list-group-item[role="option"]', count: 1)
    expect(page).to have_css('#tags-facet-search-results-status', visible: :all, exact_text: '1 suggestion')

    fill_in('Search tag', with: 'nothing matches')
    expect(page).to have_css('.list-group-item', exact_text: 'No matching tags')
    expect(page).to have_no_css('.list-group-item[role="option"]')
    expect(page).to have_css('#tags-facet-search-results-status', visible: :all, exact_text: 'No matching tags')
    expect(accessibility_node('#tags-facet-search')).to include(properties: include(expanded: false))

    find_field('Search tag').send_keys(:down)
    expect(page).to have_no_css('[aria-selected="true"]')
    expect(find_field('Search tag')['aria-activedescendant']).to be_nil

    fill_in('Search tag', with: 'Tag')
    expect(page).to have_css('.list-group-item[role="option"]', count: 3)
    expect(accessibility_node('#tags-facet-search')).to include(properties: include(expanded: true))
  end

  context 'when there are more matches than the suggestions show' do
    before do
      create(:solr_item, genres: (1..26).map { |number| format('Genre %02d', number) })
    end

    it 'says so below the suggestions, which the arrow keys skip and a click does not pick' do
      visit search_path(query: 'test')
      expect(page).to have_result_count(3)

      find_facet_section('Genre').click
      fill_in('Search genre', with: 'Genre')
      expect(page).to have_css('.list-group-item[role="option"]', count: 25)
      message = find('.list-group-item:last-child', exact_text: 'Showing the first 25 matches.')
      expect(page).to have_css('#genres-facet-search-results-status',
                               visible: :all, exact_text: '25 suggestions. Showing the first 25 matches.')
      expect(accessibility_node('#genres-facet-search-results')).to include(child_roles: ['option'] * 25)

      # Up from the box wraps to the last suggestion, then down wraps past the message to the first.
      find_field('Search genre').send_keys(:up)
      expect(page).to have_css('[aria-selected="true"]', text: 'Genre 25')
      find_field('Search genre').send_keys(:down)
      expect(page).to have_css('[aria-selected="true"]', text: 'Genre 01')

      message.click
      expect(page).to have_css('.list-group-item[role="option"]', count: 25)
      expect(page).not_to have_current_filter('Genre')
    end
  end

  it 'returns focus to the box and announces the label, not the value, after picking in a flat facet' do
    visit search_path(query: 'test')
    expect(page).to have_result_count(2)

    find_facet_section('Collection').click
    fill_in('Search collection', with: 'David')
    find('.list-group-item', text: 'David Rumsey Map Collection').click

    expect(page).to have_current_filter('Collection', 'David Rumsey Map Collection')
    expect(page).to have_field('Search collection', with: '', focused: true)
    expect(page).to have_css('#page-status', visible: :all, exact_text: 'David Rumsey Map Collection selected')
  end

  context 'when a suggested value is already checked in the facet' do
    it 'marks the suggestion, which the arrow keys reach but click and Enter do not pick' do
      visit search_path(query: 'test', tags: ['Tag 1'])
      expect(page).to have_result_count(2)

      fill_in('Search tag', with: 'Tag')
      selected_value = find_field('Search tag').ancestor('[data-controller~="facet-autocomplete"]')
                                               .find('[data-facet-autocomplete-target="hidden"]', visible: :hidden)

      expect(page).to have_css('.list-group-item[role="option"]', count: 3)
      suggestions = all('.list-group-item[role="option"]')
      expect(suggestions.map { |suggestion| suggestion.find('.facet-label').text })
        .to eq(['Tag 1', 'Tag 2', 'Tag 2 : Tag 2a'])
      marked = suggestions.first
      expect(marked).to have_css('strong', text: 'selected')

      expect(accessibility_node('.list-group-item[aria-disabled="true"]'))
        .to include(name: 'Tag 1, 2 results, selected', properties: include(disabled: true))

      marked.click
      expect(selected_value.value).to eq('')
      expect(page).to have_css('.list-group-item[role="option"]', count: 3)

      find_field('Search tag').send_keys(:down)
      expect(marked['aria-selected']).to eq('true')
      expect(find_field('Search tag')['aria-activedescendant']).to eq(marked['id'])

      find_field('Search tag').send_keys(:enter)
      expect(selected_value.value).to eq('')
      expect(page).to have_css('.list-group-item[role="option"]', count: 3)

      find_field('Search tag').send_keys(:down, :enter)

      expect(page).to have_result_count(1)
      expect(page).to have_current_filter('Tag', 'Tag 1')
      expect(page).to have_current_filter('Tag', 'Tag 2')
    end
  end
end
