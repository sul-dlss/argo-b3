# frozen_string_literal: true

module Contents
  # Builds a Content (with its ContentFileSets, ContentFileBinaries, and ContentFiles) from a Cocina
  # object's structural metadata. Cocina files that share the same filename within the Content are
  # deduplicated into a single ContentFileBinary, referenced by multiple ContentFiles.
  class Builder # rubocop:disable Metrics/ClassLength
    # Adding in batches with insert_all! is much faster than individual creates.
    BATCH_SIZE = 1000

    def self.call(...)
      new(...).call
    end

    def self.build(...)
      new(...).build
    end

    # Finds the Content for the Cocina object's lock, building it if it does not exist yet.
    # Concurrent requests (e.g., for the same object show page) may race to build the same Content;
    # the request that loses the race returns the Content built by the winner.
    # @param cocina_object [Cocina::Models::DROWithMetadata] the Cocina object to find or build Content for
    # @param immutable [Boolean] true if the Content should be marked as non-changing; a mutable Content found or
    #   built is manage files' (see Content#purpose), which takes over a Multi-Item Deposit's failed staging
    # @return [Content]
    def self.find_or_create(cocina_object:, immutable: true)
      find_content = lambda do
        next Content.take_over_failed_staging!(cocina_object) || Content.mutable_for(cocina_object) unless immutable

        Content.find_by(druid: cocina_object.externalIdentifier, lock: cocina_object.lock, immutable:)
      end

      find_content.call || ActiveRecord::Base.transaction(requires_new: true) { call(cocina_object:, immutable:) }
    rescue ActiveRecord::RecordNotUnique
      # Re-raise if the uniqueness violation was not caused by a concurrently built Content.
      find_content.call || raise
    end

    # @param cocina_object [Cocina::Models::DROWithMetadata] the Cocina object to build Content for
    # @param immutable [Boolean] true if the Content should be marked as non-changing
    # @param purpose [String] who edits the Content, if it is mutable (see Content#purpose)
    def initialize(cocina_object:, immutable: true, purpose: 'manage_files')
      @cocina_object = cocina_object
      @immutable = immutable
      @purpose = purpose
    end

    # @return [Content] the persisted Content built from the Cocina object's structural metadata
    def call
      ActiveRecord::Base.transaction do
        populate(Content.create!(druid: cocina_object.externalIdentifier, lock: cocina_object.lock, immutable:,
                                 purpose:))
      end
    end

    # @param content [Content] a persisted Content with no file sets or binaries
    # @return [Content] the Content, with file sets, files, and binaries from the Cocina object's structural metadata
    def populate(content)
      # `insert_all` is being used for efficient DB updates (instead of many small updates)
      file_set_pairs = build_content_file_sets(content:)
      binary_ids_by_filepath = build_content_file_binaries(content:, file_set_pairs:)
      build_content_files(file_set_pairs:, binary_ids_by_filepath:)
      content
    end

    # @return [Content] an unsaved, in-memory Content built from the Cocina object's structural metadata
    def build
      content = Content.new(druid: cocina_object.externalIdentifier, lock: cocina_object.lock, immutable:, purpose:)
      content_file_binaries_by_filepath = {}
      cocina_file_sets.each.with_index(1) do |cocina_file_set, position|
        content_file_set = content.content_file_sets.build(content_file_set_attrs(cocina_file_set:, position:))
        build_in_memory_content_files(content:, content_file_set:, cocina_file_set:, content_file_binaries_by_filepath:)
      end
      content
    end

    private

    def build_in_memory_content_files(content:, content_file_set:, cocina_file_set:, content_file_binaries_by_filepath:)
      Array(cocina_file_set.structural&.contains).each.with_index(1) do |cocina_file, position|
        filepath = cocina_file.filename
        content_file_binary = content_file_binaries_by_filepath[filepath] ||=
          content.content_file_binaries.build(content_file_binary_attrs(filepath:, cocina_file:))
        content_file_set.content_files.build(content_file_binary:, **content_file_attrs(cocina_file:, position:))
      end
    end

    attr_reader :cocina_object, :immutable, :purpose

    def cocina_file_sets
      Array(cocina_object.structural&.contains)
    end

    # @return [Array<Array(Cocina::Models::FileSet, Integer)>] each cocina file set paired with the id of its
    #   newly-inserted ContentFileSet
    def build_content_file_sets(content:)
      return [] if cocina_file_sets.empty?

      attrs = cocina_file_sets.each.with_index(1).map do |cocina_file_set, position|
        { content_id: content.id, **content_file_set_attrs(cocina_file_set:, position:) }
      end

      ids = attrs.each_slice(BATCH_SIZE).flat_map do |batch|
        ContentFileSet.insert_all!(batch, returning: [:id]).rows.flatten # rubocop:disable Rails/SkipsModelValidations
      end

      cocina_file_sets.zip(ids) # Pairs id with cocina file
    end

    def content_file_set_attrs(cocina_file_set:, position:)
      {
        position:,
        file_set_type: cocina_file_set.type.delete_prefix(FileSetTypes::PREFIX),
        label: cocina_file_set.label,
        external_identifier: cocina_file_set.externalIdentifier
      }
    end

    # @return [Hash<String, Integer>] the id of the newly-inserted ContentFileBinary for each distinct filename
    #   referenced by the Cocina object's file sets
    def cocina_files_by_filepath(file_set_pairs:)
      file_set_pairs.each_with_object({}) do |(cocina_file_set, _id), memo|
        Array(cocina_file_set.structural&.contains).each do |cocina_file|
          memo[cocina_file.filename] ||= cocina_file
        end
      end
    end

    def build_content_file_binaries(content:, file_set_pairs:)
      cocina_files_by_filepath = cocina_files_by_filepath(file_set_pairs:)

      return {} if cocina_files_by_filepath.empty?

      filepaths = cocina_files_by_filepath.keys
      attrs = cocina_files_by_filepath.map do |filepath, cocina_file|
        { content_id: content.id, **content_file_binary_attrs(filepath:, cocina_file:) }
      end

      ids = attrs.each_slice(BATCH_SIZE).flat_map do |batch|
        ContentFileBinary.insert_all!(batch, returning: [:id]).rows.flatten # rubocop:disable Rails/SkipsModelValidations
      end

      filepaths.zip(ids).to_h
    end

    def content_file_binary_attrs(filepath:, cocina_file:)
      {
        file_location: 'deposited',
        filepath:,
        **filepath_attributes(filepath:),
        **message_digest_attributes(cocina_file:),
        size: cocina_file.size,
        mime_type: cocina_file.hasMimeType,
        **presentation_attributes(cocina_file:)
      }
    end

    def build_content_files(file_set_pairs:, binary_ids_by_filepath:)
      attrs = file_set_pairs.flat_map do |cocina_file_set, content_file_set_id|
        Array(cocina_file_set.structural&.contains).each_with_index.map do |cocina_file, index|
          content_file_binary_id = binary_ids_by_filepath.fetch(cocina_file.filename)
          { content_file_set_id:, content_file_binary_id:, **content_file_attrs(cocina_file:, position: index + 1) }
        end
      end

      return if attrs.empty?

      attrs.each_slice(BATCH_SIZE) do |batch|
        ContentFile.insert_all!(batch) # rubocop:disable Rails/SkipsModelValidations
      end
    end

    def content_file_attrs(cocina_file:, position:)
      {
        position:,
        label: cocina_file.label,
        external_identifier: cocina_file.externalIdentifier,
        language_tag: cocina_file.languageTag,
        use: cocina_file.use,
        sdr_generated_text: cocina_file.sdrGeneratedText,
        corrected_for_accessibility: cocina_file.correctedForAccessibility,
        **access_attributes(cocina_file:),
        **administrative_attributes(cocina_file:)
      }
    end

    def filepath_attributes(filepath:)
      {
        basename: FilenameSupport.basename(filepath:),
        extname: FilenameSupport.extname(filepath:),
        path_parts: FilenameSupport.path_parts(filepath:)
      }
    end

    def message_digest_attributes(cocina_file:)
      {
        md5_digest: message_digest(cocina_file:, type: 'md5'),
        sha1_digest: message_digest(cocina_file:, type: 'sha1')
      }
    end

    def message_digest(cocina_file:, type:)
      cocina_file.hasMessageDigests.find { |digest| digest.type == type }&.digest
    end

    def access_attributes(cocina_file:)
      {
        view: cocina_file.access.view,
        download: cocina_file.access.download,
        location: cocina_file.access.location
      }
    end

    def administrative_attributes(cocina_file:)
      {
        publish: cocina_file.administrative.publish,
        preserve: cocina_file.administrative.sdrPreserve,
        shelve: cocina_file.administrative.shelve
      }
    end

    def presentation_attributes(cocina_file:)
      {
        height: cocina_file.presentation&.height,
        width: cocina_file.presentation&.width
      }
    end
  end
end
