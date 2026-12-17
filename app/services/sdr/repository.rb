# frozen_string_literal: true

module Sdr
  # Service to interact with SDR.
  class Repository
    class Error < StandardError; end
    class NotFoundResponse < Error; end
    # The object's stored cocina is no longer valid against the current cocina models.
    class InvalidCocinaError < Error; end
    # A version's stored cocina that is no longer valid against the current cocina models.
    InvalidCocina = Data.define(:cocina_hash)

    REGISTERED_BY_TAG_PREFIX = 'Registered By : '
    FIND_ALL_SLICE_SIZE = 25
    # The assembly workflow for content types that do not use assemblyWF.
    ASSEMBLY_WORKFLOWS = {
      Cocina::Models::ObjectType.geo => 'gisAssemblyWF',
      Cocina::Models::ObjectType.webarchive_seed => 'wasSeedPreassemblyWF'
    }.freeze
    # The workflow context that has closing the version create a new User Version, keeping the previous one on PURL.
    # Otherwise the latest User Version (if any) moves to the new version. The robot that ends assembly passes it on
    # when closing the version (LyberCore::Robot#close_version).
    NEW_USER_VERSION_CONTEXT = { userVersions: 'new' }.freeze

    # @param [String] druid the druid of the object
    # @return [Cocina::Models::DROWithMetadata] the returned model
    # @raise [Error] if there is an error retrieving the object
    # @raise [NotFoundResponse] if the object is not found
    # @raise [InvalidCocinaError] if the object's stored cocina is not valid
    # @param without_structural_contains [Boolean] omit the file sets; the result must not be used for an update
    def self.find(druid:, without_structural_contains: false)
      Dor::Services::Client.object(druid).find(without_structural_contains:)
    rescue Dor::Services::Client::NotFoundResponse
      raise NotFoundResponse, "Object not found: #{druid}"
    rescue Dor::Services::Client::InvalidCocinaError => e
      raise InvalidCocinaError, e.message
    end

    # @param [String] druid the druid of the object
    # @param [Integer] version the version of the object
    # @return [Cocina::Models::DROWithMetadata, InvalidCocina] the version's stored cocina,
    #   or an InvalidCocina if it is no longer valid
    # @raise [Error] if there is an error retrieving the version
    # @raise [NotFoundResponse] if the object or version is not found
    def self.find_version(druid:, version:)
      cocina_object = Dor::Services::Client.object(druid).version.find(version)
      return cocina_object unless cocina_object.is_a?(Dor::Services::Client::InvalidCocina)

      InvalidCocina.new(cocina_hash: cocina_object.to_h.except(:error_message))
    rescue Dor::Services::Client::NotFoundResponse
      raise NotFoundResponse, "Object version not found: #{druid} version #{version}"
    rescue Dor::Services::Client::Error => e
      raise Error, "Retrieving version failed: #{e.message}"
    end

    # Objects that are not found are omitted.
    # @param [Array<String>] druids the druids of the objects
    # @param [Integer] slice_size the number of druids per request
    # @return [Hash<String, Cocina::Models::DROWithMetadata>] the returned models, keyed by druid
    def self.find_all(druids:, slice_size: FIND_ALL_SLICE_SIZE)
      druids.each_slice(slice_size).flat_map do |slice_druids|
        Dor::Services::Client.objects.find_all(druids: slice_druids)
      end.index_by(&:externalIdentifier)
    end

    # Retrieve the current lock (optimistic concurrency token) for the object.
    # This is a lightweight (HEAD) request that does not transfer the full Cocina object.
    # @param [String] druid the druid of the object
    # @return [String] the current lock
    # @raise [Error] if there is an error retrieving the object
    # @raise [NotFoundResponse] if the object is not found
    def self.lock(druid:)
      Dor::Services::Client.object(druid).lock
    rescue Dor::Services::Client::NotFoundResponse
      raise NotFoundResponse, "Object not found: #{druid}"
    end

    # Retrieve the "live" solr document for the object.
    # It is recreated for the current DSA data; it is not the solr document stored in Solr.
    # @param [String] druid the druid of the object
    # @return [Hash] the Solr document
    # @raise [Error] if there is an error retrieving the object
    # @raise [NotFoundResponse] if the object is not found
    def self.find_solr(druid:)
      Dor::Services::Client.object(druid).solr(validate: false)
    rescue Dor::Services::Client::NotFoundResponse
      raise NotFoundResponse, "Object not found: #{druid}"
    end

    # @param [Cocina::Models::DRO,Cocina::Models::Collection,Cocina::Models::AdminPolicy] cocina_object
    # @param [String] description the description of the update for DSA Event
    # @param [String] user_name the sunetid of the user performing the action
    # @raise [Error] if there is an error updating the object
    # @return [Cocina::Models::DRO] the updated cocina object
    def self.update(cocina_object:, user_name:, description: nil)
      Dor::Services::Client.object(cocina_object.externalIdentifier).update(params: cocina_object,
                                                                            description:,
                                                                            user_name:)
    rescue Dor::Services::Client::Error => e
      raise Error, "Updating failed: #{e.message}"
    end

    # @param [Cocina::Models::RequestDRO,Cocina::Models::RequestCollection,Cocina::Models::RequestAdminPolicy]
    #   request_cocina_object
    # @param [String] user_name the sunetid of the user performing the action
    # @param [String] workflow_name the name of the workflow to start upon registration otherwise registrationWF
    # @param [Array<String>] tags administrative tags to add upon registration
    # @return [Cocina::Models::DRO,Cocina::Models::Collection,Cocina::Models::AdminPolicy] the registered cocina object
    # @raise [Error] if there is an error depositing the work
    def self.register(request_cocina_object:, user_name:, workflow_name: nil, tags: [])
      response_cocina_object = Dor::Services::Client.objects.register(params: request_cocina_object, user_name:)

      object_client = Dor::Services::Client.object(response_cocina_object.externalIdentifier)

      # append the "Registered by : SUNET" tag, and then uniq the array so it's not duped if the user enters it manually
      all_tags = (tags + ["#{REGISTERED_BY_TAG_PREFIX}#{user_name}"]).uniq

      # NOTE: Create administrative tags before the workflow is created, else workflows
      #       that rely on admin tags (e.g., `goobiWF`) could sporadically fail.
      object_client.administrative_tags.create(tags: all_tags)

      object_client.workflow(workflow_name || Constants::DEFAULT_WORKFLOW).create(version: '1')

      response_cocina_object
    rescue Dor::Services::Client::Error => e
      raise Error, "Registration failed: #{e.message}"
    end

    # @param [String] source_id the source_id to check for existence
    # @return [Boolean] true if an object with the source_id exists, false otherwise
    def self.source_id_exists?(source_id:)
      Dor::Services::Client.objects.find(source_id:)
      true
    rescue Dor::Services::Client::NotFoundResponse
      false
    end

    # DROs with files are assembled (e.g., to create derivatives) before accessioning; assembly closes the version.
    # Geo objects are assembled (gisAssemblyWF) only with staged files, since gisAssemblyWF rebuilds from them.
    # Web archive seeds are always assembled (wasSeedPreassemblyWF), which decides what to generate or keep.
    # Both first have their staged files moved to the assembly location, the only one their assembly reads.
    # Other objects skip assembly; closing the version starts accessioning.
    # @param [Cocina::Models::DRO, Cocina::Models::AdminPolicy, Cocina::Models::Collection] cocina_object
    # @param [String] user_name the sunetid of the user performing the action
    # @param [String] lane_id the lane to use for assembly / accessioning, defaults to 'high'
    # @param [Hash] context the workflow context for the assembly workflow. Note that closing the
    #   version does not accept a context, so only its user version mode (see NEW_USER_VERSION_CONTEXT) is passed
    #   when assembly is skipped.
    # @return [String, nil] the name of the assembly workflow started, or nil if the version was closed
    # @raise [Error] if there is an error initiating accession
    def self.accession(cocina_object:, user_name:, lane_id: 'high', context: {}) # rubocop:disable Metrics/AbcSize
      druid = cocina_object.externalIdentifier
      object_client = Dor::Services::Client.object(druid)
      # E.g., files staged in the deposit staging location before the object became geo or a seed.
      StagingSupport.move_to_assembly(druid:) if StagingSupport.stages_to_assembly?(cocina_object)
      if assemble?(cocina_object:)
        # Assembly requires the object's staging folder, even when nothing is staged.
        StagingSupport.ensure_staging_folder(cocina_object:)
        assembly_workflow_name(cocina_object:).tap do |workflow_name|
          object_client.workflow(workflow_name).create(version: cocina_object.version, lane_id:,
                                                       context: context.presence)
        end
      else
        object_client.version.close(user_name:, lane_id:, user_versions: context[:userVersions])
        nil
      end
    rescue Dor::Services::Client::Error => e
      raise Error, "Initiating accession failed: #{e.message}"
    end

    def self.assemble?(cocina_object:)
      return false unless cocina_object.dro?

      return true if CocinaSupport.webarchive_seed?(cocina_object)
      return StagingSupport.staged_files?(druid: cocina_object.externalIdentifier) if CocinaSupport.geo?(cocina_object)

      cocina_object.structural.contains.any? { |file_set| file_set.structural.contains.any? }
    end
    private_class_method :assemble?

    def self.assembly_workflow_name(cocina_object:)
      ASSEMBLY_WORKFLOWS.fetch(cocina_object.type, 'assemblyWF')
    end
    private_class_method :assembly_workflow_name

    # @param [String] druid the druid of the object
    # @param [String] lane_id lane to use for publishWF (defaults to nil)
    # @raise [Error] if there is an error initiating publish
    def self.publish(druid:, lane_id: nil)
      Dor::Services::Client.object(druid).publish(lane_id:)
    rescue Dor::Services::Client::Error => e
      raise Error, "Publishing failed: #{e.message}"
    end

    # @param [String] druid the druid of the object
    # @param [String] user_name the sunetid of the user performing the action
    # @param [String] release_target Searchworks, Earthworks, or PURL sitemap
    # @param [Boolean] release false to not release the object
    # @param [String] release_what self or collection
    # @param [String] lane_id lane to using for releaseWF (high, default, or low) if object has been published
    # @param [Time] date when the tag was made; DSA keeps whole seconds, which order an object's tags
    def self.create_release_tag(druid:, user_name:, release_target:, release:, release_what: 'self', lane_id: 'high', # rubocop:disable Metrics/ParameterLists
                                date: Time.now.utc)
      new_tag = Dor::Services::Client::ReleaseTag.new(
        to: release_target || '', # "to" must be a string; released_to is NOT NULL in DSA DB.
        who: user_name,
        what: release_what,
        release:,
        date: date.utc.iso8601
      )
      Dor::Services::Client.object(druid).release_tags.create(tag: new_tag, lane_id:)
    rescue Dor::Services::Client::Error => e
      raise Error, "Creating release tag failed: #{e.message}"
    end

    # @param [String] druid the druid of the object
    # @param [Boolean] public true to merge in collection tags (latest per target); false for only the object's own tags
    def self.release_tags(druid:, public: true)
      Dor::Services::Client.object(druid).release_tags.list(public:)
    rescue Dor::Services::Client::NotFoundResponse
      raise NotFoundResponse, "Object not found: #{druid}"
    end
  end
end
