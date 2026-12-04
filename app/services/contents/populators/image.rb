# frozen_string_literal: true

module Contents
  module Populators
    # Populates an existing Content with ContentFileSets and ContentFiles for the ContentFileBinaries
    # that are not yet part of its structure.
    # It uses a strategy for grouping by the files that share a basename (filename ignoring the extension),
    # e.g., the master, the deliverable, the OCR, and the annotations for an image, are grouped into a single
    # file set. Ported from pre-assembly's simple book content metadata creation style.
    class Image < Base
      # The mime types of the files that, when accompanying an image, indicate that a file set contains OCR.
      OCR_MIME_TYPES = [MimeTypes::XML, MimeTypes::PDF, MimeTypes::PLAIN_TEXT, MimeTypes::HTML].freeze

      # Grouping the files of a image by filename only works when the files do not have hierarchical filepaths,
      # and there are no pages to group the files into when there are no images.
      # @return [Array<Symbol>] the reasons that the content cannot be structured as a book.
      def self.disqualifying_reasons(content:, **)
        [].tap do |reasons|
          reasons << :hierarchical_filepaths if content.hierarchical_filepaths?
          reasons << :no_images if content.content_file_binaries.none? { |binary| image?(binary.mime_type) }
        end
      end

      def self.image?(mime_type)
        mime_type&.start_with?(MimeTypes::IMAGE_PREFIX) || false
      end

      delegate :image?, to: :class

      # @param [Content] content
      # @param [Cocina::Models::DROWithMetadata] cocina_object
      # @param [String] image_file_set_type type to use for a set of grouped files that include an image
      def initialize(content:, cocina_object:, image_file_set_type: FileSetTypes::IMAGE)
        @image_file_set_type = image_file_set_type
        super(content:, cocina_object:)
      end

      attr_reader :image_file_set_type

      # Base has already cleared the structure, so every binary is unassociated.
      def structure
        ordered_grouped_content_file_binaries.each_value do |content_file_binaries|
          create_content_file_set(content_file_binaries:)
        end
      end

      # New binaries join the file set for an existing file with the same basename, e.g., OCR that is
      # uploaded after the image has already been structured. The existing file set's type, label, and position
      # are left alone; re-structuring is the way to get a clean re-derivation.
      def append
        ordered_grouped_content_file_binaries.each do |basename, content_file_binaries|
          content_file_set = existing_content_file_sets_by_basename[basename]
          next create_content_file_set(content_file_binaries:) if content_file_set.nil?

          append_to_content_file_set(content_file_set:, content_file_binaries:)
        end
      end

      private

      # Whether the file set contains OCR or an image is decided by its existing and added files.
      def added_file_attributes(content_file_binary:, all_content_file_binaries:, **)
        file_attributes_for(mime_type: content_file_binary.mime_type, ocr: ocr?(all_content_file_binaries),
                            with_image: with_image?(all_content_file_binaries))
      end

      # The file sets of an image come before the file sets that are not images.
      # The index breaks ties so that the filepath ordering within each file set type is retained.
      # @return [Hash<String,Array<ContentFileBinary>>] the binaries by basename, in the order to be created.
      def ordered_grouped_content_file_binaries
        grouped_content_file_binaries.sort_by.with_index do |(_basename, content_file_binaries), index|
          [file_set_type_for(content_file_binaries) == image_file_set_type ? 0 : 1, index]
        end.to_h
      end

      # Ordering by filepath so that, e.g., page_0001 precedes page_0002 regardless of the order of upload.
      # @return [Hash<String,Array<ContentFileBinary>>] the unassociated binaries grouped by basename,
      #   in order of first appearance.
      def grouped_content_file_binaries
        unassociated_content_file_binaries.order(:filepath).group_by(&:basename)
      end

      # @return [Hash<String,ContentFileSet>] the already structured file sets by basename. When more than one
      #   file set matches a basename (possible when the structure has been edited by hand), the file set
      #   with the lowest position wins.
      def existing_content_file_sets_by_basename
        @existing_content_file_sets_by_basename ||=
          content.content_file_sets.includes(content_files: :content_file_binary)
                 .each_with_object({}) do |content_file_set, lookup|
            content_file_set.content_files.each do |content_file|
              lookup[content_file.content_file_binary.basename] ||= content_file_set
            end
          end
      end

      # Adding OCR or an image to a file set changes the attributes of the files that are already in it, e.g.,
      # a PDF becomes a transcription or the JSON becomes annotations. The existing files are only
      # updated when one of these changes, so that appending to a file set does not otherwise overwrite
      # attributes that have been edited by hand. Existing JP2s are never updated, since their attributes do not
      # depend on the file set, so that a JP2 that was set to be preserved stays preserved.
      def append_to_content_file_set(content_file_set:, content_file_binaries:)
        existing_content_files = content_file_set.content_files.to_a
        existing_content_file_binaries = existing_content_files.map(&:content_file_binary)
        all_content_file_binaries = existing_content_file_binaries + content_file_binaries
        ocr = ocr?(all_content_file_binaries)
        with_image = with_image?(all_content_file_binaries)

        create_content_files(content_file_set:, content_file_binaries:, ocr:, with_image:)
        return unless gains_ocr_or_image?(existing_content_file_binaries:, all_content_file_binaries:)

        existing_content_files.each do |content_file|
          next if content_file.mime_type == MimeTypes::JP2

          content_file.update!(**file_attributes_for(mime_type: content_file.mime_type, ocr:, with_image:))
        end
      end

      # @param [Array<ContentFileBinary>] existing_content_file_binaries the binaries already in the file set
      # @param [Array<ContentFileBinary>] all_content_file_binaries the existing and the appended binaries
      # @return [Boolean] true when appending makes the file set contain OCR or an image
      def gains_ocr_or_image?(existing_content_file_binaries:, all_content_file_binaries:)
        (ocr?(all_content_file_binaries) && !ocr?(existing_content_file_binaries)) ||
          (with_image?(all_content_file_binaries) && !with_image?(existing_content_file_binaries))
      end

      # New file sets are positioned at the end of the existing file sets by the positioning gem.
      def create_content_file_set(content_file_binaries:)
        file_set_type = file_set_type_for(content_file_binaries)
        content_file_set = content.content_file_sets.create!(file_set_type:, label: label_for(file_set_type))
        create_content_files(content_file_set:, content_file_binaries:, ocr: ocr?(content_file_binaries),
                             with_image: with_image?(content_file_binaries))
      end

      def create_content_files(content_file_set:, content_file_binaries:, ocr:, with_image:)
        content_file_binaries.each do |content_file_binary|
          content_file_set.content_files.create!(
            content_file_binary:,
            label: content_file_binary.filepath,
            **file_attributes_for(mime_type: content_file_binary.mime_type, ocr:, with_image:),
            **file_access_attributes
          )
        end
      end

      def file_attributes_for(mime_type:, ocr:, with_image:)
        Contents::FileAttributes.call(mime_type:, ocr:, with_image:, dark: dark?)
      end

      # All of the file sets are images, unless a file set contains no images at all.
      def file_set_type_for(content_file_binaries)
        return image_file_set_type if with_image?(content_file_binaries)

        FileSetTypes::OBJECT
      end

      def with_image?(content_file_binaries)
        content_file_binaries.any? { |binary| image?(binary.mime_type) }
      end

      # Whereas pre-assembly asks the user whether a batch has OCR, here it is inferred from the files
      # that are grouped into a file set.
      def ocr?(content_file_binaries)
        with_image?(content_file_binaries) && content_file_binaries.map(&:mime_type).intersect?(OCR_MIME_TYPES)
      end
    end
  end
end
