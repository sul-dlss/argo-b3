# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AggregateReports::ValueSearchForm do
  subject(:value_search_form) { described_class.call(search_form:, facet_config:, value:) }

  let(:search_form) do
    ResultsSearchForm.new(query: 'maps', collection_druids: ['druid:bc123df4567'], content_types: %w[book image])
  end

  context 'with an ANDed facet' do
    let(:facet_config) { Search::Facets::COLLECTIONS }
    let(:value) { 'druid:cd234fg5678' }

    it 'adds the value to the search' do
      expect(value_search_form.attributes).to eq('query' => 'maps',
                                                 'collection_druids' => %w[druid:bc123df4567 druid:cd234fg5678],
                                                 'content_types' => %w[book image])
    end
  end

  context 'with an ORed facet' do
    let(:facet_config) { Search::Facets::CONTENT_TYPES }
    let(:value) { 'book' }

    it 'replaces the facet selection with the value' do
      expect(value_search_form.attributes).to eq('query' => 'maps', 'collection_druids' => %w[druid:bc123df4567],
                                                 'content_types' => %w[book])
    end
  end

  context 'with no value' do
    let(:facet_config) { Search::Facets::ADMIN_POLICIES }
    let(:value) { Search::Facets::MISSING_VALUE }

    it 'searches for objects without a value' do
      expect(value_search_form.admin_policy_druids).to eq(['_missing_value'])
    end
  end
end
