# frozen_string_literal: true

module Searchers
  # Searcher that counts the objects of a search that are currently released to each discovery target,
  # as the release facets' "Currently released" value does, for an aggregate report.
  class AggregateReportRelease
    # The release facets, by the key of their target's label in release_tags.
    FACET_CONFIGS = {
      searchworks: Search::Facets::RELEASED_TO_SEARCHWORKS,
      earthworks: Search::Facets::RELEASED_TO_EARTHWORKS,
      purl_sitemap: Search::Facets::RELEASED_TO_PURL_SITEMAP
    }.freeze

    # The release facets' value for "Currently released".
    CURRENTLY_RELEASED = 'ever'

    def self.call(...)
      new(...).call
    end

    # @param search_form [ResultsSearchForm] the report's search
    # @param user_scope [Permissions::UserScope] the permission scope of the requesting user
    def initialize(search_form:, user_scope:)
      @search_form = search_form
      @user_scope = user_scope
    end

    # @return [Array<AggregateReports::Row>] a row for every target, sorted by count, highest first
    def call
      rows = FACET_CONFIGS.map do |target, facet_config|
        AggregateReports::Row.new(
          label: I18n.t(target, scope: :release_tags),
          count: solr_response.dig('facets', target.to_s, 'count') || 0,
          search_form: AggregateReports::ValueSearchForm.call(search_form:, facet_config:, value: CURRENTLY_RELEASED)
        )
      end
      AggregateReports::Row.sort(rows)
    end

    private

    attr_reader :search_form, :user_scope

    def solr_response
      @solr_response ||= Search::SolrService.post(request: solr_request)
    end

    def solr_request
      Search::ItemQueryBuilder.call(search_form:, user_scope:).merge(
        'json.facet': FACET_CONFIGS.transform_values do |facet_config|
          { type: 'query', q: facet_config.dynamic_facet.fetch(CURRENTLY_RELEASED.to_sym) }
        end.to_json,
        rows: 0
      )
    end
  end
end
