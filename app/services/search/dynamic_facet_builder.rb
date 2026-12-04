# frozen_string_literal: true

module Search
  # Service for building dynamic facets for a search
  class DynamicFacetBuilder
    def self.call(...)
      new(...).call
    end

    # @param form_field [Symbol] the form field for the dynamic facet
    # @param dynamic_facet [Hash{Symbol => String}] the dynamic facet definition (key to Solr query)
    # @param exclude_form_field [Symbol, nil] provide if the facet supports excluding values, so that its counts
    #   ignore the exclusion filter (tagged with the form field in ItemQueryBuilder#dynamic_facet_exclude_query)
    def initialize(form_field:, dynamic_facet:, exclude_form_field: nil)
      @form_field = form_field
      @dynamic_facet = dynamic_facet
      @exclude_form_field = exclude_form_field
    end

    def call
      dynamic_facet.each_with_object({}) do |(key, query), hash|
        hash["#{form_field}-#{key}"] = { type: 'query', q: query }.tap do |facet|
          facet[:domain] = { excludeTags: [form_field.to_s] } if exclude_form_field
        end
      end
    end

    private

    attr_reader :form_field, :dynamic_facet, :exclude_form_field
  end
end
