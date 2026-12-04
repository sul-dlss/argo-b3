# frozen_string_literal: true

# Serializer for ItemsRegistrationForm objects to be used with ActiveJob.
# An uploaded file cannot be serialized, so the uploaded CSV file is normalized to a CSV string
# in the csv attribute and the csv_file attribute is dropped. The embargo release date is serialized as typed, since
# it is validated as typed when the form is deserialized.
class ItemsRegistrationFormSerializer < FormSerializer
  # Checks if an argument should be serialized by this serializer.
  def klass
    ItemsRegistrationForm
  end

  private

  def serializable_attributes(form)
    form.attributes.except('csv_file').tap do |attributes|
      attributes['embargo_release_date'] = form.embargo_release_date_as_typed
      next if form.csv_file.blank?

      # When reserializing an already serialized form, csv_file is nil and csv / csv_error are retained.
      attributes['csv'] = CsvUpload::Normalizer.read(form.csv_file.path)
    rescue CsvUpload::Normalizer::Error => e
      attributes['csv_error'] = e.message
    end
  end
end
