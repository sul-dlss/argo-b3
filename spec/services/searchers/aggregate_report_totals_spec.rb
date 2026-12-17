# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Searchers::AggregateReportTotals, :solr do
  subject(:totals) { described_class.call(search_form:, user_scope:) }

  let(:user_scope) { Permissions::UserScope.new(groups: create(:user, :admin).groups) }
  let(:search_form) { ResultsSearchForm.new(content_types: ['book']) }

  def index_item(content_type:, file_count:, shelved_file_count:, preserved_size:)
    solr = Search::SolrFactory.call
    solr.add(build(:solr_item, content_type:).merge(Search::Fields::FILE_COUNT => file_count,
                                                    Search::Fields::SHELVED_FILE_COUNT => shelved_file_count,
                                                    Search::Fields::PRESERVATION_SIZE => preserved_size))
    solr.commit
  end

  before do
    index_item(content_type: 'book', file_count: 3, shelved_file_count: 2, preserved_size: 1_000_000_000)
    index_item(content_type: 'book', file_count: 4, shelved_file_count: 1, preserved_size: 500_000_000)
    index_item(content_type: 'map', file_count: 10, shelved_file_count: 10, preserved_size: 10)
  end

  it 'totals the files, shelved files, and preserved size of the objects of the search' do
    expect(totals).to eq(described_class::Totals.new(file_count: 7, shelved_file_count: 3,
                                                     preserved_size: 1_500_000_000))
  end

  context 'when no objects match' do
    let(:search_form) { ResultsSearchForm.new(content_types: ['image']) }

    it 'totals zero' do
      expect(totals).to eq(described_class::Totals.new(file_count: 0, shelved_file_count: 0, preserved_size: 0))
    end
  end
end
