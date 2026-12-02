# frozen_string_literal: true

# Methods for comparing cocina structural metadata
class StructuralSupport
  # File set and file versions are ignored, since StructuralMutator sets them to the object's version.
  # Nil values are ignored, since an attribute may be either nil or omitted depending on how the object was
  # last updated (e.g., an explicit location: nil persists in SDR, while StructuralMutator omits it).
  # @param structural [Cocina::Models::DROStructural, nil]
  # @return [Hash] the structural metadata as a hash, for comparing
  def self.normalized(structural)
    deep_compact(structural.to_h).tap do |normalized_structural|
      Array(normalized_structural[:contains]).each do |file_set|
        file_set.delete(:version)
        Array(file_set.dig(:structural, :contains)).each { |file| file.delete(:version) }
      end
    end
  end

  # Only the Resources and their files are compared, not collections or member orders.
  # @param cocina_object [Cocina::Models::DRO]
  # @param other_cocina_object [Cocina::Models::DRO]
  # @return [Boolean] whether the objects have the same Resources and files
  def self.same_file_sets?(cocina_object, other_cocina_object)
    normalized(cocina_object.structural)[:contains] == normalized(other_cocina_object.structural)[:contains]
  end

  def self.deep_compact(value)
    case value
    when Hash
      value.compact.transform_values { |nested_value| deep_compact(nested_value) }
    when Array
      value.map { |nested_value| deep_compact(nested_value) }
    else
      value
    end
  end
  private_class_method :deep_compact
end
