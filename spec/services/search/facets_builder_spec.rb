# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Search::FacetsBuilder do
  subject(:facet_json) { described_class.call(facet_configs:, search_form:).with_indifferent_access }

  let(:search_form) { ResultsSearchForm.new(languages: ['Welsh']) }

  let(:facet_configs) do
    [
      Search::Facets::OBJECT_TYPES,
      Search::Facets::ACCESS_RIGHTS,
      Search::Facets::LANGUAGES,
      Search::Facets::RELEASED_TO_EARTHWORKS
    ]
  end

  it 'returns facet json' do
    expect(facet_json).to include(
      Search::Fields::OBJECT_TYPES,
      Search::Fields::ACCESS_RIGHTS
    )
    expect(facet_json[Search::Fields::OBJECT_TYPES])
      .to include(domain: { excludeTags: [Search::Fields::OBJECT_TYPES] })
    expect(facet_json[Search::Fields::ACCESS_RIGHTS])
      .to match({
                  field: Search::Fields::ACCESS_RIGHTS,
                  domain: { excludeTags: [Search::Fields::ACCESS_RIGHTS] },
                  limit: 50,
                  numBuckets: true,
                  sort: 'index',
                  type: 'terms'
                })
    expect(facet_json[Search::Fields::LANGUAGES]).to include(missing: true)
    expect(facet_json[Search::Fields::ACCESS_RIGHTS]).not_to include(:missing)
    # Selected values are counted too (see SelectedFacetValuesBuilder spec).
    expect(facet_json).to include("#{Search::Fields::LANGUAGES}-selected")
    expect(facet_json).not_to include("#{Search::Fields::ACCESS_RIGHTS}-selected")
    # Only testing one dynamic facet here so that the test is not brittle.
    expect(facet_json).to include(
      'released_to_earthworks-today',
      'released_to_earthworks-last_7_days',
      'released_to_earthworks-last_30_days',
      'released_to_earthworks-year_to_date',
      'released_to_earthworks-ever',
      'released_to_earthworks-never'
    )
    expect(facet_json['released_to_earthworks-last_7_days'])
      .to match({
                  type: 'query',
                  q: 'released_to_earthworks_dtpsidv:[NOW/DAY-7DAYS TO *]'
                })
  end

  context 'with a dynamic facet with an excluded value' do
    let(:search_form) { ResultsSearchForm.new(identifiers_exclude: ['has_doi']) }
    let(:facet_configs) { [Search::Facets::IDENTIFIERS] }

    it 'ignores the tagged exclusion filter only in the count of the excluded value' do
      expect(facet_json['identifiers-has_doi'])
        .to match({ type: 'query', q: '+doi_ssimdv:*', domain: { excludeTags: ['identifiers'] } })
      expect(facet_json['identifiers-has_barcode']).to match({ type: 'query', q: '+barcode_id_ssimdv:*' })
    end
  end

  context 'with languages combined with And' do
    let(:search_form) { ResultsSearchForm.new(languages: %w[English Spanish], languages_operator: 'and') }
    let(:facet_configs) { [Search::Facets::LANGUAGES] }

    it 'ignores the tagged filters (the excluded languages) in the counts' do
      expect(facet_json[Search::Fields::LANGUAGES]).to include(domain: { excludeTags: [Search::Fields::LANGUAGES] })
    end
  end
end
