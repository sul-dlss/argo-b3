# frozen_string_literal: true

module Edit
  # Component for rendering edit form for serials (part label and sort key of the Folio catalog link)
  # in a collapsible section.
  # The form's object must include CocinaModels::CatalogLinksConcern.
  class SerialsComponent < ApplicationComponent
    FIELDS = %i[catalog_link_part_label catalog_link_sort_key].freeze

    def initialize(form:)
      @form = form
      super()
    end

    attr_reader :form

    # Expanded when a field has a value or an error, so that it is shown.
    def expanded?
      FIELDS.any? { |field| form.object.public_send(field).present? } ||
        form.object.errors.attribute_names.intersect?(FIELDS)
    end
  end
end
