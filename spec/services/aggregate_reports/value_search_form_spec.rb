# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AggregateReports::ValueSearchForm do
  subject(:value_search_form) { described_class.call(search_form:, facet_config:, value:) }

  let(:facet_config) { Search::Facets::COLLECTIONS }

  context 'when the search selects no value of the facet' do
    let(:search_form) { ResultsSearchForm.new(query: 'maps') }
    let(:value) { 'druid:cd234fg5678' }

    it 'adds the value to the search' do
      expect(value_search_form.attributes).to eq('query' => 'maps', 'collection_druids' => %w[druid:cd234fg5678])
    end
  end

  context 'when the search ANDs the facet values' do
    let(:search_form) do
      ResultsSearchForm.new(collection_druids: %w[druid:bc123df4567], collection_druids_operator: 'and')
    end
    let(:value) { 'druid:cd234fg5678' }

    it 'adds the value to the selection' do
      expect(value_search_form.attributes).to eq('collection_druids' => %w[druid:bc123df4567 druid:cd234fg5678],
                                                 'collection_druids_operator' => 'and')
    end
  end

  context 'when the search ORs values including the value' do
    let(:search_form) { ResultsSearchForm.new(collection_druids: %w[druid:bc123df4567 druid:cd234fg5678]) }
    let(:value) { 'druid:cd234fg5678' }

    it 'searches for the value alone' do
      expect(value_search_form.attributes).to eq('collection_druids' => %w[druid:cd234fg5678])
    end
  end

  context 'when the search selects one other value of a facet with an And/Or toggle' do
    let(:search_form) { ResultsSearchForm.new(collection_druids: %w[druid:bc123df4567]) }
    let(:value) { 'druid:cd234fg5678' }

    it 'ANDs the values' do
      expect(value_search_form.attributes).to eq('collection_druids' => %w[druid:bc123df4567 druid:cd234fg5678],
                                                 'collection_druids_operator' => 'and')
    end
  end

  context 'when the search ORs several other values' do
    let(:search_form) { ResultsSearchForm.new(collection_druids: %w[druid:bc123df4567 druid:df345gh6789]) }
    let(:value) { 'druid:cd234fg5678' }

    it 'has no search' do
      expect(value_search_form).to be_nil
    end
  end

  context 'with no value' do
    let(:search_form) { ResultsSearchForm.new }
    let(:facet_config) { Search::Facets::ADMIN_POLICIES }
    let(:value) { Search::Facets::MISSING_VALUE }

    it 'searches for objects without a value' do
      expect(value_search_form.admin_policy_druids).to eq(['_missing_value'])
    end
  end
end
