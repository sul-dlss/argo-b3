# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Searchers::ItemCount do
  let(:user_scope) { Permissions::UserScope.new(groups: create(:user, :admin).groups) }
  let(:search_form) { ResultsSearchForm.new(query: 'test') }
  let(:solr_response) { { 'response' => { 'numFound' => 42, 'docs' => [] } } }

  before do
    allow(Search::SolrService).to receive(:post).and_return(solr_response)
  end

  it 'returns the number of matching items' do
    expect(described_class.call(search_form:, user_scope:)).to eq(42)

    expect(Search::SolrService).to have_received(:post) do |args|
      solr_query = args[:request].with_indifferent_access
      expect(solr_query['q']).to eq('test')
      expect(solr_query['rows']).to eq(0)
    end
  end
end
