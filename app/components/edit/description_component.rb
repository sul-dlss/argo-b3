# frozen_string_literal: true

module Edit
  # Component for rendering the description tab of the item and collection edit forms.
  # The form's object must include FolioCatalogLinksFormConcern, CocinaModels::CatalogLinksConcern, and
  # DescriptionCsvFormConcern, and, for the item fields, CocinaModels::BarcodeConcern.
  class DescriptionComponent < ApplicationComponent
    # A field rendered first on the tab, above the FOLIO information (e.g., the edit item form's Source ID).
    renders_one :leading_field

    # @param form [ActionView::Helpers::FormBuilder] for an EditItemForm or EditCollectionForm
    # @param druid_token [String] the token for the object's druid
    # @param item_fields [Boolean] whether to render the fields only items have (barcode and serials)
    #   and the note about previewing a draft, since collections cannot be saved as a draft
    def initialize(form:, druid_token:, item_fields: true)
      @form = form
      @druid_token = druid_token
      @item_fields = item_fields
      super()
    end

    attr_reader :form, :druid_token

    def item_fields? = @item_fields

    # The first element of a pane has no top margin, so the gap below the pane heading matches the other tabs.
    # @return [String] the classes for the FOLIO information fieldset
    def folio_information_classes
      leading_field? ? 'my-fieldset' : 'my-fieldset mt-0'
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
