# frozen_string_literal: true

# Proof of concept: a form whose description is edited field by field (the description field editor), as an
# alternative to uploading a description spreadsheet. The including form provides description_hash and permits
# description_fields (DescriptionBuilder::PERMITTED_PARAMS).
module DescriptionFieldsFormConcern
  extend ActiveSupport::Concern

  DESCRIPTION_SOURCE_FIELDS = 'fields'
  DESCRIPTION_SOURCE_SPREADSHEET = 'spreadsheet'

  included do
    # Which way the description is edited: with the field editor or by uploading a spreadsheet.
    attribute :description_source, :string, default: DESCRIPTION_SOURCE_FIELDS
    # The submitted field editor params. Absent when the field editor is not shown (e.g., Refresh on deposit).
    attribute :description_fields
    validate :description_fields_must_be_valid, if: :description_fields_submitted?
  end

  # @return [Cocina::Models::Description] the description to show in the field editor
  def description_for_field_editor
    Cocina::Models::Description.new(description_hash)
  end

  private

  def description_fields_submitted?
    description_source == DESCRIPTION_SOURCE_FIELDS && description_fields.present?
  end

  # Builds the description from the submitted fields. Like description_csv_must_be_valid, this is a validation
  # rather than a before_validation callback, since a callback cannot add errors.
  # The description is replaced only when it changed, so that saving unchanged fields is not a change to save.
  def description_fields_must_be_valid
    built_description = description_from_fields
    return add_description_fields_error(:missing_title) if built_description[:title].blank?

    normalized_description = Cocina::Models::Description.new(built_description).to_h
    self.description_hash = normalized_description unless normalized_description == description_for_field_editor.to_h
  rescue DescriptionBuilder::InvalidJsonError, Cocina::Models::ValidationError, Dry::Struct::Error => e
    add_description_fields_error(:invalid, message: e.message)
  end

  # @return [Hash] the description with the submitted fields merged in
  def description_from_fields
    DescriptionBuilder.new(existing_description: description_hash.deep_symbolize_keys)
                      .build(description_fields.to_h.deep_symbolize_keys)
  end

  def add_description_fields_error(key, **)
    errors.add(:description_fields, I18n.t("edit.items.fields.description_fields.validations.#{key}", **))
  end
end
