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

    # @return [ResultsSearchForm, nil] the search, or nil when no single search can find exactly those objects
    def call
      # ANDing the value with the facet's other selected values narrows the search to the objects with it.
      return added_value_search_form if selected_values.empty? || operator == :and
      # Objects with a selected value already match the search's OR, so the value alone finds them.
      return value_alone_search_form if selected_values.include?(value)
      # With one other selected value, switching the facet to AND finds the objects with both.
      return anded_search_form if selected_values.one? && facet_config.operator_form_field

      # The search ORs several other values of a multi-valued field (e.g., collections), and
      # "(A OR B) AND C" can't be expressed within one facet.
      nil
    end

    private

    attr_reader :search_form, :facet_config, :value

    def form_field
      facet_config.form_field
    end

    def added_value_search_form
      search_form.with(form_field => [value])
    end

    def value_alone_search_form
      search_form.without(form_field => nil).with(form_field => [value])
    end

    def anded_search_form
      search_form.with(form_field => [value], facet_config.operator_form_field => 'and')
    end

    def selected_values
      search_form.public_send(form_field)
    end

    def operator
      search_form.operator_for(facet_config)
    end
  end
end
