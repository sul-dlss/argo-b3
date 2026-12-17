# frozen_string_literal: true

module Edit
  # Component for rendering the description tab of the item and collection edit forms.
  # The form's object must include FolioCatalogLinksFormConcern, CocinaModels::CatalogLinksConcern, and
  # DescriptionCsvFormConcern, and, for the item fields, CocinaModels::BarcodeConcern. With field_editor, it must also
  # include DescriptionFieldsFormConcern.
  class DescriptionComponent < ApplicationComponent
    # @param form [ActionView::Helpers::FormBuilder] for an EditItemForm or EditCollectionForm
    # @param druid_token [String] the token for the object's druid
    # @param item_fields [Boolean] whether to render the fields only items have (barcode and serials)
    #   and the note about previewing a draft, since collections cannot be saved as a draft
    # @param source_id_field [Boolean] whether to render the Source ID field first, above the FOLIO information
    # @param field_editor [Boolean] whether to offer the description field editor (a proof of concept) as an
    #   alternative to uploading a description spreadsheet
    def initialize(form:, druid_token:, item_fields: true, source_id_field: false, field_editor: false)
      @form = form
      @druid_token = druid_token
      @item_fields = item_fields
      @source_id_field = source_id_field
      @field_editor = field_editor
      super()
    end

    attr_reader :form, :druid_token

    def item_fields? = @item_fields

    def source_id_field? = @source_id_field

    def field_editor? = @field_editor

    # The first element of a pane has no top margin, so the gap below the pane heading matches the other tabs.
    # @return [String] the classes for the FOLIO information fieldset
    def folio_information_classes
      source_id_field? ? 'my-fieldset' : 'my-fieldset mt-0'
    end

    # @return [String] the Refresh on deposit help text, naming the kind of object being edited
    def refresh_help_text
      if item_fields?
        t('edit.items.fields.catalog_link_refresh.help_text.item')
      else
        t('edit.items.fields.catalog_link_refresh.help_text.collection')
      end
    end
  end
end
