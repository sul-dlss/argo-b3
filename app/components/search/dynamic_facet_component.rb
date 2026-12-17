# frozen_string_literal: true

module Search
  # Component for displaying a dynamic search facet.
  class DynamicFacetComponent < ViewComponent::Base
    def initialize(facet_counts:, search_form:, form_field:, exclude_form_field: nil, # rubocop:disable Metrics/ParameterLists
                   date_from_form_field: nil, date_to_form_field: nil)
      @facet_counts = facet_counts
      @search_form = search_form
      @form_field = form_field
      @exclude_form_field = exclude_form_field
      @date_from_form_field = date_from_form_field
      @date_to_form_field = date_to_form_field
      super()
    end

    attr_reader :facet_counts, :search_form, :form_field, :exclude_form_field, :date_from_form_field,
                :date_to_form_field

    def show?
      [form_field, exclude_form_field, date_from_form_field, date_to_form_field].compact.any? do |key|
        search_form.selected?(key:)
      end
    end

    def label
      helpers.facet_label(form_field)
    end

    # A date facet lists all of its values, including those with no objects (e.g., "Today 0").
    # Otherwise, a value with no objects is hidden, unless it is selected or excluded.
    # @return [Array<SearchResults::FacetCount>]
    def visible_facet_counts
      return facet_counts.to_a if date_range?

      facet_counts.select do |facet_count|
        facet_count.count.nonzero? || selected_or_excluded?(facet_count.value)
      end
    end

    def date_range?
      date_from_form_field.present? || date_to_form_field.present?
    end

    def render?
      visible_facet_counts.any?
    end

    private

    def selected_or_excluded?(value)
      [form_field, exclude_form_field].compact.any? { |key| search_form.selected?(key:, value:) }
    end
  end
end
