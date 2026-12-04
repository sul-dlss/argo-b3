# frozen_string_literal: true

module Search
  # Component for displaying a search input for a specific facet
  class FacetSearchComponent < ApplicationComponent
    # @param facet_search_path_helper [Proc, nil] The path helper for performing the facet search
    # @param form_field [Symbol] The form field this search is for
    # @param search_form [SearchForm] The current search form
    # @param classes [String, Array, nil] Additional CSS classes for the combox
    def initialize(facet_search_path_helper:, form_field:, search_form:, classes: nil)
      @facet_search_path_helper = facet_search_path_helper
      @form_field = form_field
      @search_form = search_form
      @classes = classes
      super()
    end

    attr_reader :form_field, :search_form, :facet_search_path_helper

    def render?
      facet_search_path_helper.present?
    end

    def data
      {
        controller: 'facet-autocomplete form-submit',
        facet_autocomplete_url_value: path,
        facet_autocomplete_one_suggestion_value: I18n.t('search.facet_search.one_suggestion'),
        facet_autocomplete_picked_value: I18n.t('search.facet_search.picked'),
        facet_autocomplete_suggestions_value: I18n.t('search.facet_search.suggestions')
      }
    end

    def classes
      merge_classes(@classes)
    end

    # Set search.facet_search_labels.<form_field> where lowercasing the facet label reads wrong (e.g., an acronym).
    def label
      I18n.t("search.facet_search_labels.#{form_field}", default: "Search #{helpers.facet_label(form_field).downcase}")
    end

    def id
      "#{form_field}-facet-search"
    end

    def results_id
      "#{id}-results"
    end

    def status_id
      "#{results_id}-status"
    end

    def description_id
      "#{id}-description"
    end

    def path
      facet_search_path_helper.call(search_form.with_attributes(page: nil))
    end
  end
end
