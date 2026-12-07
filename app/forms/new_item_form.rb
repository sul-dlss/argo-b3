# frozen_string_literal: true

# Form object for registering a new Item (DRO)
# Note that this is a subclass of CocinaModels::Dro, not ApplicationForm. See README for explanation.
class NewItemForm < CocinaModels::Dro
  RELEASE_TAGS_ATTRIBUTES = :release_tags_attributes

  # Keeps the "item" param key and field names (e.g., item[title]) rather than "new_item".
  model_name_for :item

  include Voids::PermittedParams
  include EmbargoFormConcern
  include TitleFormConcern
  include TagsFormConcern
  include CollectionFormConcern
  include CatalogRecordIdFormConcern
  include DescriptionCsvFormConcern
  include DescriptionChoiceFormConcern

  SOURCE_ID_PROVIDED_CHOICE = 'provide'
  SOURCE_ID_GENERATE_CHOICE = 'generate'

  attribute :source_id_choice, :string, default: SOURCE_ID_PROVIDED_CHOICE

  attribute :source_id_prefix, :string
  normalizes :source_id_prefix, with: ->(source_id_prefix) { source_id_prefix.strip.delete_suffix(':') }
  validates :source_id_prefix, presence: true, if: -> { source_id_choice == SOURCE_ID_GENERATE_CHOICE }

  has_one :release_tags

  before_validation :generate_source_id, if: lambda {
    source_id_choice == SOURCE_ID_GENERATE_CHOICE && source_id_prefix.present?
  }

  def initialize(attributes = {})
    super
    build_release_tags unless release_tags
    derive_with_embargo
  end

  def self.permitted_params
    super.reject { |param| nested_release_tags_attributes?(param) } +
      [{ RELEASE_TAGS_ATTRIBUTES => ReleaseTagsForm.permitted_params }]
  end

  def self.nested_release_tags_attributes?(param)
    param.is_a?(Hash) && param.key?(RELEASE_TAGS_ATTRIBUTES)
  end
  private_class_method :nested_release_tags_attributes?

  def create!(user_name:)
    super

    release_tags.create!(druid:, user_name:)
  end

  private

  def generate_source_id
    self.source_id = "#{source_id_prefix}:#{SecureRandom.uuid}"
    self.source_id_choice = SOURCE_ID_PROVIDED_CHOICE
  end
end
