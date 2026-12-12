# frozen_string_literal: true

require 'voids/form_serializer'

# Serializer for ApplicationForm objects to be used with ActiveJob (see Voids::FormSerializer).
class FormSerializer < Voids::FormSerializer
  # Serializers for forms that cannot be serialized by FormSerializer alone.
  # These take precedence over FormSerializer.
  def self.form_serializers
    [ItemsRegistrationFormSerializer]
  end

  # ActiveJob performs its own serializer lookup when serializing job arguments, but its lookup is
  # only available once ActiveJob::Arguments has been loaded. Use this when serializing a form
  # outside of a job (e.g., FormValidationAction).
  # @param form [ApplicationForm] the form to be serialized
  # @return [Class] the serializer for the form
  def self.for(form)
    form_serializers.find { |form_serializer| form_serializer.serialize?(form) } || self
  end

  # Checks if an argument should be serialized by this serializer.
  def klass
    ApplicationForm
  end
end
