# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Search::CompositeFacetLabels do
  let(:apo_druid) { 'druid:bc123df4567' }
  let(:collection_druid) { 'druid:gh456jk7890' }
  let(:license_uri) { 'https://creativecommons.org/publicdomain/zero/1.0/legalcode' }
  let(:search_form) do
    ResultsSearchForm.new(admin_policy_druids: [apo_druid], collection_druids: [collection_druid],
                          licenses: [license_uri])
  end

  before do
    allow(Search::SolrService).to receive(:post) do |request:|
      field = JSON.parse(request[:'json.facet']).keys.first
      bucket_val = case field
                   when Search::Fields::APO_TITLE_DRUID then "University Archives:#{apo_druid}"
                   when Search::Fields::COLLECTION_TITLE_DRUIDS then "David Rumsey Map Collection:#{collection_druid}"
                   when Search::Fields::LICENSE_LABEL_URI then "CC Zero 1.0:#{license_uri}"
                   end
      { 'facets' => { field => { 'buckets' => [{ 'val' => bucket_val }] } } }
    end
  end

  describe '.call' do
    it 'returns a hash of id to label for each selected composite facet value' do
      expect(described_class.call(search_form:)).to eq(
        apo_druid => 'University Archives',
        collection_druid => 'David Rumsey Map Collection',
        license_uri => 'CC Zero 1.0'
      )
    end
  end

  context 'when composite facet values are excluded' do
    let(:search_form) { ResultsSearchForm.new(collection_druids_exclude: [collection_druid]) }

    it 'returns the labels of the excluded values' do
      expect(described_class.call(search_form:)).to eq(collection_druid => 'David Rumsey Map Collection')
    end
  end

  context 'when the filtered objects have unselected values that outrank the selected ones' do
    let(:other_collection_druid) { 'druid:xq878dw4249' }
    let(:unselected_collection_druid) { 'druid:mn123pq4567' }
    let(:search_form) do
      ResultsSearchForm.new(collection_druids: [collection_druid],
                            collection_druids_exclude: [other_collection_druid])
    end

    before do
      allow(Search::SolrService).to receive(:post).and_return(
        'facets' => {
          Search::Fields::COLLECTION_TITLE_DRUIDS => {
            'buckets' => [
              { 'val' => "Pimento Berries:#{unselected_collection_druid}", 'count' => 5760 },
              { 'val' => "David Rumsey Map Collection:#{collection_druid}", 'count' => 5760 },
              { 'val' => "Arcadia's test collection:#{other_collection_druid}", 'count' => 112 }
            ]
          }
        }
      )
    end

    it 'returns the labels of only the selected and excluded values' do
      expect(described_class.call(search_form:)).to eq(
        collection_druid => 'David Rumsey Map Collection',
        other_collection_druid => "Arcadia's test collection"
      )
    end

    it 'requests every bucket' do
      described_class.call(search_form:)
      expect(Search::SolrService).to have_received(:post) do |request:|
        facet = JSON.parse(request[:'json.facet'])[Search::Fields::COLLECTION_TITLE_DRUIDS]
        expect(facet['limit']).to eq(-1)
      end
    end
  end

  context 'when no composite facets are selected' do
    let(:search_form) { ResultsSearchForm.new }

    it 'returns an empty hash without querying Solr' do
      expect(described_class.call(search_form:)).to eq({})
      expect(Search::SolrService).not_to have_received(:post)
    end
  end
end
