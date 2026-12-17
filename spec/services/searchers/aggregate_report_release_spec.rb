# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Searchers::AggregateReportRelease, :solr do
  subject(:rows) { described_class.call(search_form:, user_scope:) }

  let(:user_scope) { Permissions::UserScope.new(groups: create(:user, :admin).groups) }
  let(:search_form) { ResultsSearchForm.new(content_types: ['book']) }

  before do
    create(:solr_item, content_type: 'book', released_to_searchworks: true, released_to_earthworks: false,
                       released_to_purl_sitemap: true)
    create(:solr_item, content_type: 'book', released_to_searchworks: true, released_to_earthworks: false,
                       released_to_purl_sitemap: false)
    create(:solr_item, content_type: 'map', released_to_searchworks: true, released_to_earthworks: true,
                       released_to_purl_sitemap: true)
  end

  it 'counts the objects currently released to each target, sorted by count' do
    expect(rows.map { |row| [row.label, row.count] })
      .to eq([['SearchWorks', 2], ['Search engines', 1], ['EarthWorks', 0]])
  end

  it 'links each target to a search for the objects currently released to it' do
    expect(rows.first.search_form.attributes).to eq('content_types' => ['book'], 'released_to_searchworks' => ['ever'])
  end
end
