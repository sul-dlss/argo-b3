# frozen_string_literal: true

# Proof of concept: previews for the description field editor in the Description tab of the item edit form.
# The edited description is saved with the item edit form (see DescriptionFieldsFormConcern).
class DescriptionsController < ApplicationController
  before_action :load_cocina_object

  # For each field_type the editor submits: the key DescriptionBuilder returns its entries under, the cocina model of
  # an entry, and whether the entry's partial (descriptions/_<field_type>_fields) takes that model rather than a hash.
  FIELDS = {
    'title' => { result_key: :title, model: Cocina::Models::Title, partial_takes_model: true },
    'note' => { result_key: :note, model: Cocina::Models::DescriptiveValue, partial_takes_model: true },
    'language' => { result_key: :language, model: Cocina::Models::Language, partial_takes_model: true },
    'contributor' => { result_key: :contributor, model: Cocina::Models::Contributor },
    'subject' => { result_key: :subject, model: Cocina::Models::DescriptiveValue },
    'form' => { result_key: :form, model: Cocina::Models::DescriptiveValue },
    'event' => { result_key: :event, model: Cocina::Models::Event },
    'related_resource' => { result_key: :relatedResource, model: Cocina::Models::RelatedResource }
  }.freeze

  # Returns the cocina JSON for one entry's fields, shown in its JSON editor.
  def field_json
    authorize! @cocina_object, with: ObjectPolicy, to: :edit?

    field = FIELDS.fetch(params.require(:field_type))
    entry = DescriptionBuilder.new(existing_description: {}).build(description_params)[field[:result_key]]&.first
    return head(:unprocessable_content) unless entry

    render json: field[:model].new(entry).to_h
  rescue DescriptionBuilder::InvalidJsonError, Cocina::Models::ValidationError, Dry::Struct::Error
    head :unprocessable_content
  end

  # Renders one entry's fields from the JSON typed in its JSON editor.
  def render_field
    authorize! @cocina_object, with: ObjectPolicy, to: :edit?

    field_type = params.require(:field_type)
    field = FIELDS.fetch(field_type)
    entry = JSON.parse(params.require(:json)).deep_symbolize_keys
    entry = field[:model].new(entry) if field[:partial_takes_model]

    render partial: "descriptions/#{field_type}_fields", locals: { field_type.to_sym => entry }
  rescue JSON::ParserError, Cocina::Models::ValidationError, Dry::Struct::Error
    head :unprocessable_content
  end

  private

  def load_cocina_object
    @cocina_object = Sdr::Repository.find(druid: params.expect(:druid))
  end

  # The editor's fields are named as in the item edit form (item[description_fields][...]).
  # permit rather than expect, which drops arrays of hashes (e.g., the titles) unless declared as [[...]].
  def description_params
    params.require(:item).require(:description_fields)
          .permit(DescriptionBuilder::PERMITTED_PARAMS).to_h.deep_symbolize_keys
  end
end
