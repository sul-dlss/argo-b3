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

  context 'when a suggested value is already checked in the facet' do
    it 'marks the suggestion, which the arrow keys reach but click and Enter do not pick' do
      visit search_path(query: 'test', tags: ['Tag 1'])
      expect(page).to have_result_count(2)

      fill_in('Search tag', with: 'Tag')
      selected_value = find_field('Search tag').ancestor('[role="combobox"]')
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
