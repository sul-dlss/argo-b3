# frozen_string_literal: true

module Searchers
  # Searcher that totals the files, shelved files, and preserved size of the objects of a search,
  # for an aggregate report.
  class AggregateReportTotals
    # @!attribute file_count [Integer]
    # @!attribute shelved_file_count [Integer]
    # @!attribute preserved_size [Integer] bytes
    Totals = Data.define(:file_count, :shelved_file_count, :preserved_size)

    SUMS = {
      file_count: Search::Fields::FILE_COUNT,
      shelved_file_count: Search::Fields::SHELVED_FILE_COUNT,
      preserved_size: Search::Fields::PRESERVATION_SIZE
    }.freeze

    def self.call(...)
      new(...).call
    end

    # @param search_form [ResultsSearchForm] the report's search
    # @param user_scope [Permissions::UserScope] the permission scope of the requesting user
    def initialize(search_form:, user_scope:)
      @search_form = search_form
      @user_scope = user_scope
    end

    # @return [Totals]
    def call
      # Solr returns sums as floats, and leaves them out when no objects match.
      Totals.new(**SUMS.keys.index_with { |name| solr_response.dig('facets', name.to_s).to_i })
    end

    private

    attr_reader :search_form, :user_scope

    def solr_response
      @solr_response ||= Search::SolrService.post(request: solr_request)
    end

    def solr_request
      Search::ItemQueryBuilder.call(search_form:, user_scope:).merge(
        'json.facet': SUMS.transform_values { |field| "sum(#{field})" }.to_json,
        rows: 0
      )
    end
  end
end
