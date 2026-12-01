# frozen_string_literal: true

module MultiItemDeposit
  # Checks an object's open version for files that were saved but not deposited, which a Multi-Item Deposit replaces.
  # For a Draft, only the Resources and their files are compared with the last deposited version.
  class UndepositedFilesCheck
    def self.call(...)
      new(...).call
    end

    # @param cocina_object [Cocina::Models::DROWithMetadata] the object, with its version open
    # @param version [Integer] the open version
    def initialize(cocina_object:, version:)
      @cocina_object = cocina_object
      @version = version
    end

    # @return [Symbol, nil] the key of the discovery warning, if any
    def call
      if version == 1
        :first_version_files if Array(cocina_object.structural&.contains).any?
      else
        draft_warning_key
      end
    end

    private

    attr_reader :cocina_object, :version

    # A legacy version has no stored cocina, and a version's stored cocina may no longer be valid, so its files can't
    # be compared. Since the check only warns, a failure to read the version is reported the same way rather than
    # stopping Discovery.
    def draft_warning_key
      last_deposited_cocina_object = find_last_deposited_version
      if last_deposited_cocina_object.nil? || last_deposited_cocina_object.is_a?(Sdr::Repository::InvalidCocina)
        return :draft_files_not_comparable
      end

      :draft_file_changes unless StructuralSupport.same_file_sets?(cocina_object, last_deposited_cocina_object)
    rescue Sdr::VersionService::Error, Sdr::Repository::Error, Dor::Services::Client::Error => e
      Honeybadger.notify(e)
      :draft_files_not_comparable
    end

    # @return [Cocina::Models::DROWithMetadata, Sdr::Repository::InvalidCocina, nil] the last deposited version's
    #   stored cocina, or nil if it has none
    def find_last_deposited_version
      last_deposited_version = version - 1
      inventory_version = Sdr::VersionService.inventory(druid:).find do |object_version|
        object_version.versionId == last_deposited_version
      end
      return unless inventory_version&.cocina?

      Sdr::Repository.find_version(druid:, version: last_deposited_version)
    end

    def druid
      cocina_object.externalIdentifier
    end
  end
end
