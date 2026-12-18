# frozen_string_literal: true

module Contents
  module Populators
    # Base class for populators, which populate an existing Content with ContentFileSets and ContentFiles
    # for the ContentFileBinaries that are not yet part of its structure.
    #
    # Subclasses implement a particular strategy by overriding #structure and #append. A subclass that can
    # only handle some contents also overrides .disqualifying_reasons, which PopulatorSelector uses both to
    # select a populator and to explain the selection.
    class Base
      # Clears the existing structure and then builds it from all of the binaries.
      def self.structure(content:, cocina_object:)
        content.content_file_sets.destroy_all

        new(content:, cocina_object:).structure
      end

      # Adds to the existing structure for the binaries that are not yet part of it.
      def self.append(...)
        new(...).append
      end

      # Adds files to an existing file set (e.g., from the Edit resource form), after its files. See #add.
      def self.add(content:, cocina_object:, content_file_set:, content_file_binaries:)
        new(content:, cocina_object:).add(content_file_set:, content_file_binaries:)
      end

      # @return [String] the label shown to users, e.g., Book (one resource per page)
      def self.label
        I18n.t("edit.contents.structure.populators.#{name.demodulize.underscore}")
      end

      # @return [Array<Symbol>] the reasons that this populator cannot be used for the content.
      def self.disqualifying_reasons(**)
        []
      end

      # @param [Content] content
      # @param [Cocina::Models::DROWithMetadata] cocina_object
      def initialize(content:, cocina_object:)
        @content = content
        @cocina_object = cocina_object
      end

      # Builds the structure from the binaries, which are all unassociated since .structure cleared it.
      def structure
        raise NotImplementedError
      end

      def append
        raise NotImplementedError
      end

      # Adds the binaries to the file set, giving each new file the attributes that appending would give it in
      # that file set (see #added_file_attributes). Unlike appending, the file set's existing files are left
      # unchanged.
      # @param [ContentFileSet] content_file_set
      # @param [Array<ContentFileBinary>] content_file_binaries unassociated binaries to add
      def add(content_file_set:, content_file_binaries:)
        existing_content_file_binaries = content_file_set.content_files.includes(:content_file_binary)
                                                         .map(&:content_file_binary)
        all_content_file_binaries = existing_content_file_binaries + content_file_binaries
        content_file_binaries.each do |content_file_binary|
          content_file_set.content_files.create!(
            content_file_binary:,
            label: content_file_binary.filepath,
            **added_file_attributes(content_file_set:, content_file_binary:, all_content_file_binaries:),
            **file_access_attributes
          )
        end
      end

      private

      attr_reader :content, :cocina_object

      # Subclasses override when a file's attributes depend on the other files in its file set.
      # @param [ContentFileSet] content_file_set the file set the file is added to
      # @param [ContentFileBinary] content_file_binary the binary of the added file
      # @param [Array<ContentFileBinary>] all_content_file_binaries the file set's existing and added binaries
      # @return [Hash] the attributes of the added file (e.g., preserve, shelve, publish, use, label)
      def added_file_attributes(content_file_binary:, **)
        Contents::FileAttributes.call(mime_type: content_file_binary.mime_type, dark: dark?)
      end

      def unassociated_content_file_binaries
        content.content_file_binaries.unassociated
      end

      def default_file_access
        @default_file_access ||= Contents::DefaultFileAccess.new(access: cocina_object.access)
      end

      def file_access_attributes
        default_file_access.attributes
      end

      def dark?
        default_file_access.dark?
      end

      # Labels are numbered per file set type, e.g., Page 1, Page 2, Object 1. When appending,
      # numbering continues from the file sets that already exist.
      # @param [String] name the name to number, e.g., Video file; defaults to the file set type
      def label_for(file_set_type, name: file_set_type.capitalize)
        file_set_type_counts[file_set_type] += 1
        "#{name} #{file_set_type_counts[file_set_type]}"
      end

      def file_set_type_counts
        @file_set_type_counts ||= numbered_content_file_sets.reorder(nil).group(:file_set_type).count
                                                            .tap do |counts|
          counts.default = 0
        end
      end

      # @return [ActiveRecord::Relation<ContentFileSet>] the existing file sets that label numbering continues from
      def numbered_content_file_sets
        content.content_file_sets
      end
    end
  end
end
