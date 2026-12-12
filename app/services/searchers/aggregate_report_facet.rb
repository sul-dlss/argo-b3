# frozen_string_literal: true

module Searchers
  # Searcher that counts the objects of a search with each value of a facet's field, for an aggregate report.
  # Unlike the search facets, every value is returned, along with the objects without a value, and the counts respect
  # all of the search's filters, including those of ORed facets.
  class AggregateReportFacet
    def self.call(...)
      new(...).call
    end

    # @param search_form [ResultsSearchForm] the report's search
    # @param facet_config [Search::Facets::Config]
    # @param user_scope [Permissions::UserScope] the permission scope of the requesting user
    def initialize(search_form:, facet_config:, user_scope:)
      @search_form = search_form
      @facet_config = facet_config.with(missing_value: true)
      @user_scope = user_scope
    end

    # @return [Array<AggregateReports::Row>] sorted by count, highest first
    def call
      rows = facet_counts.map do |facet_count|
        AggregateReports::Row.new(
          label: facet_count.label,
          count: facet_count.count,
          search_form: AggregateReports::ValueSearchForm.call(search_form:, facet_config:, value: facet_count.value)
        )
      end
      AggregateReports::Row.sort(rows)
    end

    private

    attr_reader :search_form, :facet_config, :user_scope

    def facet_counts
      SearchResults::FacetCounts.new(solr_response:, facet_config:)
    end

    def solr_response
      Search::SolrService.post(request: solr_request)
    end

    def solr_request
      Search::ItemQueryBuilder.call(search_form:, user_scope:).merge(
        'json.facet': {
          facet_config.facet_field => Search::FacetBuilder.call(field: facet_config.facet_field, limit: -1,
                                                                missing_value: true)
        }.to_json,
        rows: 0
      )
    end
  end
end
