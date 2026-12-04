# frozen_string_literal: true

module Search
  # Component for displaying a single facet search result (for stimulus-autocomplete).
  # A value already checked or excluded in the facet is marked, as the facet's list shows it, and can't be picked.
  class FacetSearchResultComponent < ViewComponent::Base
    with_collection_parameter :facet_count

    # @param facet_count [SearchResults::FacetCount]
    # @param search_form [SearchForm] the current search form
    # @param facet_config [Search::Facets::Config] the facet being searched
    def initialize(facet_count:, search_form:, facet_config:)
      @facet_count = facet_count
      @search_form = search_form
      @facet_config = facet_config
      super()
    end

    attr_reader :facet_count, :search_form, :facet_config

    delegate :value, :count, :label, to: :facet_count

    # @return [String, nil] 'selected' or 'excluded' when the value is already checked or excluded in the facet
    def marker
      if search_form.selected?(key: facet_config.form_field, value:)
        'selected'
      elsif excluded?
        'excluded'
      end
    end

    def excluded?
      facet_config.exclude_form_field.present? && search_form.selected?(key: facet_config.exclude_form_field, value:)
    end

    # Every suggestion is named "<label>, <count> results", followed by its marker if it has one.
    def option_aria
      name = [label, result_count, marker].compact.join(', ')
      return { label: name } unless marker

      { disabled: true, label: name }
    end

    private

    def result_count
      I18n.t('search.facet_search.result_count', count:, formatted_count: helpers.number_with_delimiter(count))
    end
  end
end
