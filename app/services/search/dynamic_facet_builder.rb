# frozen_string_literal: true

module Search
  # Service for building dynamic facets for a search
  class DynamicFacetBuilder
    def self.call(...)
      new(...).call
    end

    # @param form_field [Symbol] the form field for the dynamic facet
    # @param dynamic_facet [Hash{Symbol => String}] the dynamic facet definition (key to Solr query)
    # @param excluded_values [Array<String>] the facet's excluded values. Each is counted ignoring the exclusion
    #   filter (tagged with the form field in ItemQueryBuilder#dynamic_facet_exclude_query), so that it shows how
    #   many objects it removes; the other values are counted against the current results.
    def initialize(form_field:, dynamic_facet:, excluded_values: [])
      @form_field = form_field
      @dynamic_facet = dynamic_facet
      @excluded_values = excluded_values
    end

    def call
      dynamic_facet.each_with_object({}) do |(key, query), hash|
        hash["#{form_field}-#{key}"] = { type: 'query', q: query }.tap do |facet|
          facet[:domain] = { excludeTags: [form_field.to_s] } if excluded_values.include?(key.to_s)
        end
      end
    end

    private

    attr_reader :form_field, :dynamic_facet, :excluded_values
  end
end
