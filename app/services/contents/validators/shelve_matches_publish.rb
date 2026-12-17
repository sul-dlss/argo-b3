# frozen_string_literal: true

module Contents
  module Validators
    # Validates that every file's Shelve matches its Publish, for content types whose Shelve follows Publish
    # (see Contents::SeparateShelve). Violations are errors, so that they are fixed before depositing.
    class ShelveMatchesPublish < Default
      # @return [Contents::Validators::Result]
      def call
        content_file_sets.each.with_index(1) do |content_file_set, index|
          name = resource_name_for(content_file_set:, index:)
          content_file_set.content_files.each do |content_file|
            next if content_file.shelve == content_file.publish

            errors << "#{name} file #{content_file.filepath} must have the same publish and shelve settings"
          end
        end

        result
      end
    end
  end
end
