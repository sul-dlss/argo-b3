# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Search::FacetSearchResultComponent, type: :component do
  let(:component) { described_class.new(facet_count:, search_form:, facet_config: Search::Facets::COLLECTIONS) }
  let(:facet_count) { SearchResults::FacetCount.new(value: 'druid:bc123df4567', label: 'Maps of Africa', count: 120) }
  let(:search_form) { ResultsSearchForm.new(query: 'test') }

  it 'renders the label, also as the autocomplete label, but keys the autocomplete value on the druid' do
    render_inline(component)

    item = page.find('li.list-group-item[role="option"][data-autocomplete-value="druid:bc123df4567"]')
    expect(item['data-autocomplete-label']).to eq('Maps of Africa')
    expect(item).to have_css('.facet-label', exact_text: 'Maps of Africa')
    expect(item).to have_css('.facet-count', text: '120')
    expect(item).to have_no_css('del')
    expect(item).to have_no_css('strong')
    expect(item['aria-disabled']).to be_nil
    expect(item['aria-label']).to eq('Maps of Africa, 120 results')
  end

  context 'when the count is in the thousands' do
    let(:facet_count) { SearchResults::FacetCount.new(value: 'Maps of Europe', count: 1234) }

    it 'formats the count as the facet list does' do
      render_inline(component)

      expect(page).to have_css('.facet-count', text: '1,234')
      expect(page).to have_css('[role="option"][aria-label="Maps of Europe, 1,234 results"]')
    end
  end

  context 'when the count is 1' do
    let(:facet_count) { SearchResults::FacetCount.new(value: 'druid:bc123df4567', label: 'Maps of Africa', count: 1) }

    it 'names the suggestion with a singular result' do
      render_inline(component)

      expect(page).to have_css('[role="option"][aria-label="Maps of Africa, 1 result"]')
    end

    context 'when the value is checked in the facet' do
      let(:search_form) { ResultsSearchForm.new(query: 'test', collection_druids: ['druid:bc123df4567']) }

      it 'keeps the marker after the count' do
        render_inline(component)

        expect(page).to have_css('[role="option"][aria-label="Maps of Africa, 1 result, selected"]')
      end
    end
  end

  context 'when the value is checked in the facet' do
    let(:search_form) { ResultsSearchForm.new(query: 'test', collection_druids: ['druid:bc123df4567']) }

    it 'marks the suggestion selected and unavailable' do
      render_inline(component)

      item = page.find('li.list-group-item[role="option"][aria-disabled="true"]')
      expect(item['aria-label']).to eq('Maps of Africa, 120 results, selected')
      expect(item).to have_css('.facet-label', exact_text: 'Maps of Africa')
      expect(item).to have_no_css('del')
      expect(item).to have_css('.facet-count + span strong', text: 'selected')
    end
  end

  context 'when the value is excluded in the facet' do
    let(:facet_count) { SearchResults::FacetCount.new(value: 'druid:bc123df4567', label: 'Maps of Asia', count: 75) }
    let(:search_form) { ResultsSearchForm.new(query: 'test', collection_druids_exclude: ['druid:bc123df4567']) }

    it 'strikes the suggestion through and marks it excluded and unavailable' do
      render_inline(component)

      item = page.find('li.list-group-item[role="option"][aria-disabled="true"]')
      expect(item['aria-label']).to eq('Maps of Asia, 75 results, excluded')
      expect(item).to have_css('.facet-label del', text: 'Maps of Asia')
      expect(item).to have_css('.facet-count + span strong', text: 'excluded')
    end
  end

  context 'when another facet has the value checked' do
    let(:facet_count) { SearchResults::FacetCount.new(value: 'Tag 1', count: 3) }
    let(:component) { described_class.new(facet_count:, search_form:, facet_config: Search::Facets::TAGS) }
    let(:search_form) { ResultsSearchForm.new(query: 'test', projects: ['Tag 1']) }

    it 'does not mark the suggestion' do
      render_inline(component)

      item = page.find('li.list-group-item[role="option"]')
      expect(item['aria-disabled']).to be_nil
      expect(item).to have_no_css('strong')
    end
  end
end
