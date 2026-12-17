# frozen_string_literal: true

module SearchResults
  # Search results for items (DROs, collections, or APOs)
  class Items
    include Enumerable

    # @param facet_labels [Hash<String, String>] id => label for selected composite facet values,
    #   passed to SearchResults::FacetCounts
    def initialize(solr_response:, per_page:, facet_labels: {})
      @solr_response = solr_response
      @per_page = per_page
      @facet_labels = facet_labels
    end

    # @yield [SearchResult::Item] each item
    def each(&)
      return enum_for(:each) unless block_given?

      @solr_response['response']['docs'].each.with_index(1) do |solr_doc, index|
        yield Item.new(solr_doc:, index: index + start_result)
      end
    end

    def total_results
      @solr_response['response']['numFound']
    end

    def page
      (start_result / per_page) + 1
    end

    def total_pages
      (total_results.to_f / per_page).ceil
    end

    attr_reader :solr_response, :per_page

    def to_ary
      to_a
    end

    # @param facet_config [Search::Facets::Config]
    # @return [FacetCounts, DynamicFacetCounts] the counts for the facet from this response
    def facet_counts_for(facet_config)
      return DynamicFacetCounts.new(solr_response:, facet_config:) if facet_config.dynamic_facet.present?

      FacetCounts.new(solr_response:, facet_config:, labels: facet_labels)
    end

    private

    attr_reader :facet_labels

    def start_result
      @solr_response['response']['start']
    end
  end
end
