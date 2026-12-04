# frozen_string_literal: true

module Search
  # Component for the suggestions of a facet search (for stimulus-autocomplete): up to `limit` suggestions,
  # then a message row when nothing matches or when there are more matches than it shows.
  # The message row isn't a suggestion: it isn't an option, so the arrow keys skip it and it can't be picked, and
  # it is hidden from screen readers, which hear it through the search box's status instead.
  class FacetSearchResultsComponent < ViewComponent::Base
    # @param facet_counts [Array<SearchResults::FacetCount>] the matches, up to one more than `limit`
    # @param limit [Integer] the most suggestions to show
    # @param search_form [SearchForm] the current search form
    # @param facet_config [Search::Facets::Config] the facet being searched
    def initialize(facet_counts:, limit:, search_form:, facet_config:)
      @facet_counts = facet_counts
      @limit = limit
      @search_form = search_form
      @facet_config = facet_config
      super()
    end

    attr_reader :search_form, :facet_config

    def shown_facet_counts
      @facet_counts.first(@limit)
    end

    # @return [String, nil]
    def message
      if @facet_counts.empty?
        I18n.t("search.facet_search.no_matches.#{facet_config.form_field}")
      elsif @facet_counts.size > @limit
        I18n.t('search.facet_search.more_matches', count: @limit)
      end
    end
  end
end
