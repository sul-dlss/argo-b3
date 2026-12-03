# frozen_string_literal: true

module Searchers
  # Searcher for a basic facet
  class Facet
    include Search::Fields

    def self.call(...)
      new(...).call
    end

    # @param search_form [SearchForm]
    # @param facet_config [Search::Facets::FacetConfig] configuration for the facet
    # @param limit [Integer, nil] maximum number of facet values to return
    # @param page [Integer, nil] optional page number for paged facets
    # @param user_scope [Permissions::UserScope] the permission scope of the requesting user
    def initialize(search_form:, facet_config:, user_scope:, limit: nil, page: nil)
      @search_form = search_form
      @user_scope = user_scope
      @facet_config = facet_config
      @limit = limit || facet_config.limit
      @page = page
    end

    # @return [SearchResults::FacetCounts] search results
    def call
      SearchResults::FacetCounts.new(solr_response:, facet_config:, labels:)
    end

    private

    attr_reader :search_form, :user_scope, :facet_config, :limit, :page

    delegate :facet_field, :alpha_sort, to: :facet_config

    def solr_response
      Search::SolrService.post(request: solr_request)
    end

    def solr_request
      Search::ItemQueryBuilder.call(search_form:, user_scope:).merge(
        {
          'json.facet': facet_json.to_json,
          rows: 0
        }
      )
    end

    def facet_json
      {
        facet_field => Search::FacetBuilder.call(field: facet_field, tag: facet_config.field, alpha_sort:, limit:,
                                                 page:, missing_value: facet_config.missing_value,
                                                 exclude: Search::FacetsBuilder.exclude?(facet_config:, search_form:))
      }.merge(selected_facet_json)
    end

    # Selected values are listed on the first page only.
    def first_page?
      page.blank? || page == 1
    end

    # Labels for selected values that none of the search's objects has (see SearchResults::FacetCounts).
    def labels
      return {} unless first_page? && facet_config.composite_facet_field

      Search::CompositeFacetLabels.call(search_form:, facet_configs: [facet_config])
    end

    def selected_facet_json
      return {} unless first_page?

      Search::SelectedFacetValuesBuilder.call(facet_config:, search_form:)
    end
  end
end
