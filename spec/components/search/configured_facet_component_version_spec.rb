# frozen_string_literal: true

require 'rails_helper'

# The Version facet's Solr field is numeric, so its Solr values are Integers. Unlike
# configured_facet_component_spec.rb, the facet counts are built from a Solr response.
RSpec.describe Search::ConfiguredFacetComponent, type: :component do
  let(:component) { described_class.new(facet_config:, facet_counts:, search_form:) }
  let(:facet_config) { Search::Facets::VERSIONS }
  let(:field) { Search::Fields::VERSION }
  let(:facet_counts) { SearchResults::FacetCounts.new(solr_response:, facet_config:) }
  let(:facet_json) do
    { field => { type: 'terms', field:, limit: 100 } }
      .merge(Search::SelectedFacetValuesBuilder.call(facet_config:, search_form:))
  end
  let(:solr_response) do
    {
      'responseHeader' => { 'params' => { 'json.facet' => facet_json.to_json } },
      'facets' => {
        field => { 'buckets' => [{ 'val' => 1, 'count' => 4 }, { 'val' => 2, 'count' => 5 }], 'numBuckets' => 2 },
        "#{field}-selected" => { 'count' => 5, '0' => { 'count' => 5 } }
      }
    }
  end

  context 'when a version is selected' do
    let(:search_form) { ResultsSearchForm.new(versions: ['2']) }

    it 'renders a checkbox with a distinct id for each version, listing the selected version once, checked' do
      render_inline(component)

      expect(page).to have_unchecked_field('1', type: 'checkbox')
      expect(page).to have_checked_field('2', type: 'checkbox', count: 1)
      ids = page.all('input[type="checkbox"]').pluck('id')
      expect(ids.uniq.size).to eq(2)
    end
  end

  context 'when a version is excluded' do
    let(:search_form) { ResultsSearchForm.new(versions_exclude: ['2']) }

    it 'renders the version as excluded' do
      render_inline(component)

      expect(page).to have_css('label del', text: '2')
      expect(page).to have_link('Remove exclude 2', href: '/search')
      expect(page).to have_no_link('Exclude 2')
    end
  end
end
