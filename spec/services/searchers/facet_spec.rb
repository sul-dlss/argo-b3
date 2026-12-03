# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Searchers::Facet do
  let(:user) { create(:user, :admin) }
  let(:user_scope) { Permissions::UserScope.new(groups: user.groups) }
  let(:results) { described_class.call(search_form:, facet_config:, user_scope:) }
  let(:search_form) { ResultsSearchForm.new(query:) }
  let(:query) { 'test' }
  let(:facet_config) { Search::Facets::Config.new(field: Search::Fields::PROJECTS_EXPLODED) }
  let(:solr_response) do
    {
      'facets' => {
        Search::Fields::PROJECTS_EXPLODED => {
          'buckets' => [
            { 'val' => 'Project 1', 'count' => 2 },
            { 'val' => 'Project 2', 'count' => 1 }
          ]
        }
      }
    }
  end

  before do
    allow(Search::SolrService).to receive(:post).and_return(solr_response)
  end

  it 'returns search results from Solr' do
    expect(results).to be_a(SearchResults::FacetCounts)
    expect(results.solr_response).to eq(solr_response)

    # This tests the parts of the query that aren't tested by ItemQueryBuilder spec.
    expect(Search::SolrService).to have_received(:post) do |args|
      solr_query = args[:request].with_indifferent_access
      expect(solr_query['q']).to eq(query)
      facet_json = JSON.parse(solr_query['json.facet']).with_indifferent_access
      # Only testing one field here so that the test is not brittle.
      expect(facet_json[Search::Fields::PROJECTS_EXPLODED])
        .to match({
                    type: 'terms',
                    field: 'exploded_project_tag_ssimdv',
                    sort: 'count',
                    numBuckets: true
                  })
      expect(solr_query['rows']).to eq(0)
    end
  end

  context 'when alpha_sort is true' do
    let(:facet_config) { Search::Facets::Config.new(field: Search::Fields::PROJECTS_EXPLODED, alpha_sort: true) }

    it 'includes sort in the Solr request' do
      results
      expect(Search::SolrService).to have_received(:post) do |args|
        solr_query = args[:request]
        facet_json = JSON.parse(solr_query[:'json.facet']).with_indifferent_access
        expect(facet_json[Search::Fields::PROJECTS_EXPLODED][:sort]).to eq('index')
      end
    end
  end

  context 'when limit is provided' do
    let(:results) { described_class.call(search_form:, facet_config:, limit: 5, user_scope:) }

    it 'includes limit in the Solr request' do
      results
      expect(Search::SolrService).to have_received(:post) do |args|
        solr_query = args[:request].with_indifferent_access
        facet_json = JSON.parse(solr_query[:'json.facet']).with_indifferent_access
        expect(facet_json[Search::Fields::PROJECTS_EXPLODED][:limit]).to eq(5)
      end
    end
  end

  context 'when the facet is an :or facet with selected values' do
    let(:facet_config) { Search::Facets::LANGUAGES }
    let(:search_form) { ResultsSearchForm.new(query:, languages: ['Welsh']) }
    let(:results) { described_class.call(search_form:, facet_config:, page:, user_scope:) }
    let(:page) { nil }

    def facet_json
      facet_json = nil
      expect(Search::SolrService).to have_received(:post) do |args|
        facet_json = JSON.parse(args[:request][:'json.facet']).with_indifferent_access
      end
      facet_json
    end

    it 'ignores the facet filters and counts the selected values' do
      results
      expect(facet_json.dig(Search::Fields::LANGUAGES, :domain, :excludeTags)).to eq([Search::Fields::LANGUAGES])
      expect(facet_json).to include("#{Search::Fields::LANGUAGES}-selected")
    end

    context 'when not the first page' do
      let(:page) { 2 }

      it 'does not count the selected values' do
        results
        expect(facet_json[Search::Fields::LANGUAGES][:domain]).to be_present
        expect(facet_json).not_to include("#{Search::Fields::LANGUAGES}-selected")
      end
    end
  end

  context 'when ANDed collections have no objects in common', :solr do
    let(:facet_config) { Search::Facets::COLLECTIONS }
    let(:search_form) do
      ResultsSearchForm.new(collection_druids: ['druid:bc123df4567', 'druid:gh456jk7890'],
                            collection_druids_operator: 'and')
    end

    before do
      allow(Search::SolrService).to receive(:post).and_call_original
      create(:solr_item, collection_druids: ['druid:bc123df4567'], collection_titles: ['David Rumsey Map Collection'])
      create(:solr_item, collection_druids: ['druid:gh456jk7890'], collection_titles: ['University Archives'])
    end

    it 'labels the selected collections with their titles' do
      expect(results.map { |facet_count| [facet_count.value, facet_count.label, facet_count.count] })
        .to eq([['druid:bc123df4567', 'David Rumsey Map Collection', 0],
                ['druid:gh456jk7890', 'University Archives', 0]])
    end
  end
end
