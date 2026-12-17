# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Searchers::AggregateReportFacet, :solr do
  subject(:rows) { described_class.call(search_form:, facet_config:, user_scope:) }

  let(:user_scope) { Permissions::UserScope.new(groups: create(:user, :admin).groups) }
  let(:search_form) { ResultsSearchForm.new }
  let(:facet_config) { Search::Facets::COLLECTIONS }

  before do
    create(:solr_item, druid: 'druid:bc123df4567', content_type: 'book',
                       collection_druids: %w[druid:cc111cc1111 druid:dd222dd2222], collection_titles: %w[Maps Atlases])
    create(:solr_item, druid: 'druid:cd234fg5678', content_type: 'book',
                       collection_druids: %w[druid:cc111cc1111], collection_titles: %w[Maps])
    create(:solr_item, druid: 'druid:df345gh6789', content_type: 'image',
                       collection_druids: %w[druid:ff333ff3333], collection_titles: %w[Photos])
    create(:solr_item, druid: 'druid:fg456hj7890', content_type: 'map', collection_druids: [], collection_titles: [])
  end

  it 'counts the objects with each value, with no value, sorted by count and then label' do
    expect(rows.map { |row| [row.label, row.count] })
      .to eq([['Maps', 2], ['Atlases', 1], ['No value', 1], ['Photos', 1]])
  end

  it 'links each value to a search for its objects' do
    expect(rows.map { |row| row.search_form.collection_druids })
      .to eq([%w[druid:cc111cc1111], %w[druid:dd222dd2222], %w[_missing_value], %w[druid:ff333ff3333]])
  end

  context 'with an ORed facet selected in the search' do
    let(:search_form) { ResultsSearchForm.new(content_types: %w[book image]) }
    let(:facet_config) { Search::Facets::CONTENT_TYPES }

    it 'counts only the objects of the search' do
      expect(rows.map { |row| [row.label, row.count] }).to eq([['book', 2], ['image', 1]])
    end
  end

  context 'with several collections ORed in the search' do
    let(:search_form) { ResultsSearchForm.new(collection_druids: %w[druid:cc111cc1111 druid:ff333ff3333]) }

    it 'links the selected collections, but not another collection of their objects' do
      expect(rows.map { |row| [row.label, row.search_form&.collection_druids] })
        .to eq([['Maps', %w[druid:cc111cc1111]], ['Atlases', nil], ['Photos', %w[druid:ff333ff3333]]])
    end
  end

  context 'when the user can read no objects' do
    let(:user_scope) { Permissions::UserScope.new(groups: []) }

    it 'counts no objects' do
      expect(rows).to eq([])
    end
  end
end
