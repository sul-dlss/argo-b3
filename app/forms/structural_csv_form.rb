# frozen_string_literal: true

# Form for updating structural metadata via CSV upload, replacing the structure (see SingleObjectCsvUploadConcern).
# Only the upload is validated here; the rows are validated by StructuralCsv::Import.
class StructuralCsvForm < ApplicationForm
  include SingleObjectCsvUploadConcern

  # Whether files omitted from the CSV may be deleted.
  attribute :allow_file_deletion, :boolean, default: false

  # The cocina type URI selected in manage files, which may not have been saved yet (see StructuralCsv::Import).
  attribute :content_type, :string

  # @param content [Content] the mutable Content to update
  # @return [Dry::Monads::Result] see StructuralCsv::Import
  def import(content:)
    StructuralCsv::Import.call(rows: numbered_rows, content:, content_type:, allow_file_deletion:)
  end
end
