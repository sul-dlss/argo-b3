# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Searchers::FacetQuery do
  let(:user) { create(:user, :admin) }
  let(:user_scope) { Permissions::UserScope.new(groups: user.groups) }
  let(:results) { described_class.call(search_form:, facet_config: Search::Facets::MIMETYPES, facet_query: 'project', user_scope:) }
  let(:search_form) { ResultsSearchForm.new(query:) }
  let(:query) { 'test' }
  let(:solr_response) do
    {
      'response' => {
        'facet_counts' => {
          'facet_fields' => {
            Search::Fields::MIMETYPES => ['Project 1', 2, 'Project 2', 1]
          }
        }
      }
    }
  end

  before do
    allow(Search::SolrService).to receive(:post).and_return(solr_response)
  end

  it 'returns search results from Solr' do
    expect(results).to be_a(SearchResults::FacetQueryCounts)
    expect(results.solr_response).to eq(solr_response)

    # This tests the parts of the query that aren't tested by ItemQueryBuilder spec.
    expect(Search::SolrService).to have_received(:post) do |args|
      solr_query = args[:request].with_indifferent_access
      expect(solr_query['q']).to eq(query)
      expect(solr_query['facet']).to be true
      # Mimetypes is under Or, so its filter tag is excluded.
      expect(solr_query['facet.field']).to eq(["{!ex=#{Search::Fields::MIMETYPES}}#{Search::Fields::MIMETYPES}"])
      expect(solr_query['facet.contains']).to eq('project')
      expect(solr_query['facet.contains.ignoreCase']).to be(true)
      expect(solr_query['rows']).to eq(0)
      expect(solr_query).not_to have_key('facet.sort')
      expect(solr_query).not_to have_key('facet.limit')
    end
  end

  context 'when alpha_sort is true' do
    let(:results) { described_class.call(search_form:, facet_config: Search::Facets::PROJECTS, facet_query: 'project', user_scope:) }

    it 'includes sort and no tag exclusion in the Solr request' do
      results
      expect(Search::SolrService).to have_received(:post) do |args|
        solr_query = args[:request].with_indifferent_access
        expect(solr_query['facet.sort']).to eq('alpha')
        # Projects is under And with no exclude field, so its checked values still narrow the suggestions.
        expect(solr_query['facet.field']).to eq([Search::Facets::PROJECTS.facet_field])
      end
    end
  end

  context 'when limit is provided' do
    let(:results) { described_class.call(search_form:, facet_config: Search::Facets::MIMETYPES, facet_query: 'project', limit: 5, user_scope:) }

    it 'includes limit in the Solr request' do
      results
      expect(Search::SolrService).to have_received(:post) do |args|
        solr_query = args[:request].with_indifferent_access
        expect(solr_query['facet.limit']).to eq(5)
      end
    end
  end

  context 'when the facet is under Or' do
    let(:results) { described_class.call(search_form:, facet_config: Search::Facets::GENRES, facet_query: 'map', user_scope:) }
    let(:search_form) { ResultsSearchForm.new(query:, genres: ['Maps']) }

    it 'excludes the facet\'s filter tag' do
      results
      expect(Search::SolrService).to have_received(:post) do |args|
        solr_query = args[:request].with_indifferent_access
        expect(solr_query['facet.field']).to eq(["{!ex=#{Search::Fields::GENRES}}#{Search::Fields::GENRES}"])
      end
    end
  end

  context 'when the facet is under And with an exclude field' do
    let(:results) { described_class.call(search_form:, facet_config: Search::Facets::GENRES, facet_query: 'map', user_scope:) }
    let(:search_form) { ResultsSearchForm.new(query:, genres: ['Maps'], genres_operator: 'and') }

    it 'excludes the facet\'s filter tag' do
      results
      expect(Search::SolrService).to have_received(:post) do |args|
        solr_query = args[:request].with_indifferent_access
        expect(solr_query['facet.field']).to eq(["{!ex=#{Search::Fields::GENRES}}#{Search::Fields::GENRES}"])
      end
    end
  end

  context 'when the facet is composite' do
    let(:results) do
      described_class.call(search_form:, facet_config: Search::Facets::ADMIN_POLICIES, facet_query: 'archives',
                           user_scope:)
    end

    it 'excludes the tag of the filter field and facets on the composite field' do
      results
      expect(Search::SolrService).to have_received(:post) do |args|
        solr_query = args[:request].with_indifferent_access
        expect(solr_query['facet.field'])
          .to eq(["{!ex=#{Search::Fields::APO_DRUID}}#{Search::Fields::APO_TITLE_DRUID}"])
      end
    end
  end
end
