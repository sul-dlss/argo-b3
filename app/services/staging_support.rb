# frozen_string_literal: true

# Methods for staging support, such as constructing file paths.
class StagingSupport
  # @return [Array<String>] the staging locations, in the order searched
  def self.locations
    [Settings.staging_location, Settings.assembly_location]
  end

  # The assembly of geo objects (gisAssemblyWF) and web archive seeds (wasSeedPreassemblyWF) reads staged files
  # only from the assembly location.
  # @param [Cocina::Models::DRO, Cocina::Models::AdminPolicy, Cocina::Models::Collection] cocina_object
  # @return [Boolean] true if the object's files are always staged to the assembly location
  def self.stages_to_assembly?(cocina_object)
    CocinaSupport.geo?(cocina_object) || CocinaSupport.webarchive_seed?(cocina_object)
  end

  # @param [Cocina::Models::DRO, Cocina::Models::AdminPolicy, Cocina::Models::Collection] cocina_object
  # @return [String] the staging location for the object's files when none are staged yet
  def self.location_for(cocina_object:)
    stages_to_assembly?(cocina_object) ? Settings.assembly_location : Settings.staging_location
  end

  # Seconds to wait before each retry of writing into a staging directory that vanished.
  DIRECTORY_RETRY_DELAYS = [0.1, 0.5, 1].freeze

  # Creates the directory, then yields to write into it. SDR's cleanup of other objects deletes druid tree directories
  # left empty (e.g., /dor/assembly/cb), from other hosts sharing the mount, so a directory can vanish while it is
  # being created or before it is written into; that raises Errno::ENOENT, and both are retried.
  # @param [String] directory the directory to create
  # @yield optionally, to write into the directory
  def self.create_directory(directory)
    attempts = 0
    begin
      FileUtils.mkdir_p(directory)
      yield if block_given?
    rescue Errno::ENOENT
      raise if attempts == DIRECTORY_RETRY_DELAYS.size

      sleep(DIRECTORY_RETRY_DELAYS[attempts])
      attempts += 1
      retry
    end
  end

  def self.staging_filepath(druid:, filepath:, staging_location: Settings.staging_location)
    File.join(staging_content_path(druid:, staging_location:), filepath)
  end

  def self.staging_content_path(druid:, staging_location: Settings.staging_location)
    druid_tree_folder = DruidTools::Druid.new(druid, staging_location).path
    File.join(druid_tree_folder, 'content')
  end

  # @return [String, nil] the path of the staged file in the first staging location that has it
  def self.find_staged_filepath(druid:, filepath:)
    locations.each do |staging_location|
      content_path = File.expand_path(staging_content_path(druid:, staging_location:))
      staged_filepath = File.expand_path(filepath, content_path)
      # Rejects filepaths (e.g., with ..) that resolve outside the content directory.
      next unless staged_filepath.start_with?("#{content_path}/")
      return staged_filepath if File.file?(staged_filepath)
    end
    nil
  end

  # Creates the staging content directory for the object in the location it stages to, unless some staging location
  # already has the druid's folder.
  # @param [Cocina::Models::DRO, Cocina::Models::AdminPolicy, Cocina::Models::Collection] cocina_object
  def self.ensure_staging_folder(cocina_object:)
    druid = cocina_object.externalIdentifier
    return if locations.any? { |staging_location| File.directory?(DruidTools::Druid.new(druid, staging_location).path) }

    create_directory(staging_content_path(druid:, staging_location: location_for(cocina_object:)))
  end

  # Deletes the staging content directory for the druid in every staging location.
  def self.delete_staged_files(druid:)
    locations.each { |staging_location| FileUtils.rm_rf(staging_content_path(druid:, staging_location:)) }
  end

  # Deletes the druid's staged files in the staging location that are not among the given filepaths, then any
  # directories left empty.
  # @param filepaths [Array<String>] the filepaths (relative to the content directory) to keep
  def self.delete_staged_files_except(druid:, filepaths:, staging_location:)
    content_path = staging_content_path(druid:, staging_location:)
    kept_filepaths = filepaths.to_set
    Dir.glob('**/*', base: content_path).each do |path|
      full_path = File.join(content_path, path)
      FileUtils.rm_f(full_path) if File.file?(full_path) && kept_filepaths.exclude?(path)
    end
    delete_empty_directories(content_path)
  end

  # @return [Boolean] true if the staging content directory for the druid in any staging location contains files
  #   (including in subdirectories)
  def self.staged_files?(druid:)
    staged_location(druid:).present?
  end

  # @return [String, nil] the first staging location with staged files for the druid
  def self.staged_location(druid:)
    locations.find { |staging_location| staged_files_in?(druid:, staging_location:) }
  end

  # Files stay staged until accessioning completes, so a staged file has not yet been deposited.
  # @param [Array<String>] filepaths the filepaths to check
  # @return [Set<String>] those of the filepaths that are staged for the druid
  def self.staged_filepaths(druid:, filepaths:)
    staging_location = staged_location(druid:)
    return Set.new if staging_location.nil?

    filepaths.select { |filepath| File.file?(staging_filepath(druid:, filepath:, staging_location:)) }.to_set
  end

  # Moves the druid's staged files from the deposit staging location to the assembly location (see
  # stages_to_assembly?), replacing any files already in the assembly location.
  def self.move_to_assembly(druid:)
    return unless staged_files_in?(druid:, staging_location: Settings.staging_location)

    assembly_druid_path = DruidTools::Druid.new(druid, Settings.assembly_location).path
    FileUtils.rm_rf(assembly_druid_path)
    create_directory(File.dirname(assembly_druid_path)) do
      FileUtils.mv(DruidTools::Druid.new(druid, Settings.staging_location).path, assembly_druid_path)
    end
  end

  def self.staged_files_in?(druid:, staging_location:)
    content_path = staging_content_path(druid:, staging_location:)
    Dir.glob('**/*', base: content_path).any? { |path| File.file?(File.join(content_path, path)) }
  end
  private_class_method :staged_files_in?

  # Children before parents, so that a directory holding only empty directories is deleted too.
  def self.delete_empty_directories(content_path)
    Dir.glob('**/*/', base: content_path).reverse_each do |path|
      full_path = File.join(content_path, path)
      Dir.rmdir(full_path) if Dir.empty?(full_path)
    end
  end
  private_class_method :delete_empty_directories
end
