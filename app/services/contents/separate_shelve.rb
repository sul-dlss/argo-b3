# frozen_string_literal: true

module Contents
  # Only webarchive-binary items set a file's Shelve separately from its Publish, since their files are usually
  # shelved (to web-archiving-stacks) but not published. For every other content type, Shelve follows Publish,
  # so changing an item away from webarchive-binary sets each file's Shelve to its Publish.
  class SeparateShelve
    # @param content_type [String] the cocina type URI of the object
    # @return [Boolean] true if the files' Shelve is set separately from Publish
    def self.content_type?(content_type)
      content_type == Cocina::Models::ObjectType.webarchive_binary
    end

    # @param previous_content_type [String] the object's saved cocina type URI
    # @param content_type [String] the object's edited cocina type URI
    def initialize(previous_content_type:, content_type:)
      @previous_content_type = previous_content_type
      @content_type = content_type
    end

    # @return [Boolean] true if the files' Shelve must be changed to match their Publish
    def apply?
      self.class.content_type?(previous_content_type) && !self.class.content_type?(content_type)
    end

    # @param content [Content]
    def apply_to_content!(content)
      ContentFile.where(content_file_set: content.content_file_sets.reorder(nil))
                 .update_all('shelve = publish') # rubocop:disable Rails/SkipsModelValidations
    end

    # @param structural_props [Hash] the props of a cocina structural, which are updated
    def apply_to_cocina_structural!(structural_props)
      Array(structural_props[:contains]).each do |file_set_props|
        Array(file_set_props.dig(:structural, :contains)).each do |file_props|
          administrative = file_props[:administrative]
          file_props[:administrative] = administrative.merge(shelve: administrative[:publish])
        end
      end
    end

    private

    attr_reader :previous_content_type, :content_type
  end
end
