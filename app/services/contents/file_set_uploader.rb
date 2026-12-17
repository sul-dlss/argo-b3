# frozen_string_literal: true

module Contents
  # Adds uploaded files to a file set (Resource) of a mutable Content, after its files (e.g., from the Edit resource
  # form). Each file goes in the folder of the file set's first file, and gets the attributes that appending would give
  # it in that file set (see Populators::Base#add). Files that should be ignored (e.g., .DS_Store) are skipped.
  class FileSetUploader
    def self.call(...)
      new(...).call
    end

    # @param [ContentFileSet] content_file_set
    # @param [Array<ActionDispatch::Http::UploadedFile>] files
    # @return [Array<String>] the filepaths the files would be added at, skipping the files that are ignored
    def self.filepaths_for(content_file_set:, files:)
      filepaths_by_file(content_file_set:, files:).values.reject { |filepath| IgnoreFileService.call(filepath:) }
    end

    # @return [Hash<ActionDispatch::Http::UploadedFile,String>] the filepath each file would be added at
    def self.filepaths_by_file(content_file_set:, files:)
      path_parts = content_file_set.content_files.first&.path_parts || []
      files.index_with { |file| File.join(*path_parts, File.basename(file.original_filename)) }
    end

    # @param [ContentFileSet] content_file_set
    # @param [Array<ActionDispatch::Http::UploadedFile>] files the files to add, none of whose filepaths is used
    #   in the Content (see .filepaths_for)
    # @param [Cocina::Models::DROWithMetadata] cocina_object with the access selected while managing files applied
    # @param [String] content_type the content type selected while managing files
    def initialize(content_file_set:, files:, cocina_object:, content_type:)
      @content_file_set = content_file_set
      @files = files
      @cocina_object = cocina_object
      @content_type = content_type
    end

    # The binaries are built first, outside of a transaction, since Active Storage stores an attached file only once
    # its binary's save commits. BinaryBuilder skips the files that are ignored.
    def call
      filepaths_by_file = self.class.filepaths_by_file(content_file_set:, files:)
      Contents::BinaryBuilder.call(content:, files: files.each_with_index.to_h { |file, index| [index, file] },
                                   paths: files.each_with_index.to_h { |file, index| [index, filepaths_by_file[file]] })
      ActiveRecord::Base.transaction { add_to_content_file_set(filepaths: filepaths_by_file.values) }
    end

    private

    attr_reader :content_file_set, :files, :cocina_object, :content_type

    delegate :content, to: :content_file_set

    def add_to_content_file_set(filepaths:)
      # Selecting the populator first populates the mime types of the new binaries, which it uses.
      selected_populator = populator
      content_file_binaries = content.content_file_binaries.unassociated.where(filepath: filepaths).path_order.to_a
      return if content_file_binaries.empty?

      selected_populator.add(content:, cocina_object:, content_file_set:, content_file_binaries:)
    end

    # Selected as for appending. This also populates the mime types of the unassociated binaries.
    def populator
      Contents::PopulatorSelector.call(content:, cocina_object:, content_type:).actual_populator
    end
  end
end
