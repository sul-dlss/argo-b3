# frozen_string_literal: true

module AggregateReports
  # Builds the search for exactly the objects of a report's search that have a value of a facet's field.
  class ValueSearchForm
    def self.call(...)
      new(...).call
    end

    # @param search_form [ResultsSearchForm] the report's search
    # @param facet_config [Search::Facets::Config]
    # @param value [String] the value, possibly Search::Facets::MISSING_VALUE
    def initialize(search_form:, facet_config:, value:)
      @search_form = search_form
      @facet_config = facet_config
      @value = value
    end

    # Adding the value to an ORed selection would widen the search, so for an ORed facet the value replaces the
    # selection. It is then still within the report's search, since the facets ORed for reports (e.g., content type)
    # have a single value per object, so objects with the value were already among those selected.
    # @return [ResultsSearchForm]
    def call
      form_field = facet_config.form_field
      base_form = search_form.operator_for(facet_config) == :or ? search_form.without(form_field => nil) : search_form
      base_form.with(form_field => [value])
    end

    private

    attr_reader :search_form, :facet_config, :value
  end
end
