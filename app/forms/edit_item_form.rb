# frozen_string_literal: true

# Form object for editing an Item (DRO)
# Note that this is a subclass of CocinaModels::Dro, not ApplicationForm. See README for explanation.
class EditItemForm < CocinaModels::Dro
  # Keeps the "item" param key and field names (e.g., item[title]) rather than "edit_item".
  model_name_for :item

  # description_hash and tags are derived from other fields rather than submitted.
  # description_fields is a nested hash, permitted below rather than as a scalar.
  def self.immutable_attributes
    %i[description_hash tags description_fields]
  end

  def self.permitted_params
    super + [{ description_fields: DescriptionBuilder::PERMITTED_PARAMS }]
  end

  include Voids::PermittedParams
  include EditCocinaObjectFormConcern
  include LockFormConcern
  include DescriptionCsvFormConcern
  include DescriptionFieldsFormConcern
  include EmbargoFormConcern
  include FileAccessFormConcern
  include ContentDepositFormConcern
  include NewUserVersionFormConcern
  include CollectionFormConcern
  include CatalogRecordIdFormConcern
  include CatalogRecordIdExistsFormConcern
  include FolioCatalogLinksFormConcern
  include DepositRecipientsFormConcern

  # A refreshed description would replace the spreadsheet's description.
  validate :description_csv_file_absent_when_refreshed
  validate :description_csv_must_be_valid, if: -> { description_csv_file.present? && !catalog_link_refresh? }

  # catalog_record_id is not form-only, since changing it can move refresh and serials to another Folio catalog link.
  form_only_attributes :with_embargo, :limit_collection_by_apo, :description_csv_file, :overwrite_file_access,
                       :recipient_ids, :description_source, :description_fields

  private

  # A change to the access is applied to the files of the cocina object and, unless depositing, of the content.
  def around_content_save(accession:)
    overwrite = content_file_access_overwrite
    yield
    # The content has no unsaved changes, so it matches what is deposited.
    accession ? content&.destroy! : overwrite_content_file_access!(overwrite)
  ensure
    rebase_content_lock
  end
end
