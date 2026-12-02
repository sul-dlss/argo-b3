# frozen_string_literal: true

module Search
  # Component to display a single current filter applied to a search.
  # A filter has multiple values for a checkbox facet, joined by the facet's operator.
  class CurrentFilterComponent < ViewComponent::Base
    def initialize(form_field:, values:, search_form:, facet_labels: {})
      @form_field = form_field
      @values = values
      @search_form = search_form
      @facet_labels = facet_labels
      super()
    end

    attr_reader :form_field, :values, :search_form, :facet_labels

    def label
      return values_label unless field_label?

      "#{field_label} > #{values_label}"
    end

    def remove_path
      # Some attributes (e.g., dates) are single values rather than arrays.
      remove_value = values.one? ? values.first : values
      url_for(search_form.without({ form_field => remove_value, page: nil }))
    end

    def query?
      form_field == 'query'
    end

    # Multi-Item Deposit and druid list names already say what they are, so the field label would repeat it.
    def field_label?
      advanced_query? || (!query? && !stored_list?)
    end

    def multi_item_deposit?
      form_field == 'multi_item_deposit_action_ids'
    end

    # A filter by the id of a stored list of objects: a Multi-Item Deposit or a druid list.
    def stored_list?
      multi_item_deposit? || form_field == 'druid_list_ids'
    end

    private

    def advanced_query?
      query? && search_form.advanced?
    end

    def values_label
      values.map { |value| value_label(value) }.join(" #{operator.upcase} ")
    end

    def operator
      facet_config = Search::Facets.find_config_by_form_field(form_field)
      facet_config ? search_form.operator_for(facet_config) : :and
    end

    def field_label
      return t('search.advanced') if advanced_query?

      helpers.facet_label(form_field)
    end

    def value_label(value)
      return stored_list_name(value) if stored_list?

      facet_config = Search::Facets.find_config_by_form_field(form_field) ||
                     Search::Facets.find_config_by_exclude_form_field(form_field)
      # Values for dynamic facets (and "No value") may need to be mapped to user-friendly labels.
      return helpers.facet_value_label(value) if facet_config&.dynamic_facet || Search::Facets.missing_value?(value)
      # Composite facet values are selected by id (e.g., druid), so resolve the label to display instead.
      return facet_labels.fetch(value, value) if facet_config&.composite_facet_field

      value
    end

    # Multi-Item Deposits and druid lists are selected by id, so show their names instead.
    def stored_list_name(id)
      (multi_item_deposit? ? MultiItemDepositAction : DruidList).find(id).name
    end
  end
end
