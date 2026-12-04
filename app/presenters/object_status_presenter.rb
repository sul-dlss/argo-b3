# frozen_string_literal: true

# Presenter for determining the deposit status of an object.
class ObjectStatusPresenter
  include ManageFilesHelper

  # Every status returned by #status, from in progress to done.
  STATUSES = %i[initiating staging staging_failed error assembling depositing draft registered deposited].freeze
  # The statuses in each group, as counted and sorted on a Multi-Item Deposit's page, in the order sorted there.
  STATUS_GROUPS = {
    errors: %i[staging_failed error],
    not_deposited: %i[draft registered],
    in_progress: %i[initiating staging assembling depositing],
    complete: %i[deposited]
  }.freeze

  # @param process_errors [Array<Dor::Services::Client::Objects::WorkflowError>] the object's Processes in error
  #   (see Sdr::WorkflowService.process_errors)
  # @param initiating [Boolean] true if the object's deposit is being initiated but has not yet started staging
  def initialize(druid:, process_errors:, version_service:, content:, initiating: false)
    @druid = druid
    @process_errors = process_errors
    @version_service = version_service
    @content = content
    @initiating = initiating
  end

  attr_reader :druid

  def bare_druid
    DruidSupport.bare_druid_from(druid)
  end

  def status
    # For the purposes of the status, treating these states as mutually exclusive.
    # However, they are not logically exclusive, e.g., an object that is staging
    # is in draft.
    # Thus, the order of these statements is potentially significant.
    return :staging if content&.staging?
    return :staging_failed if content&.staging_failed?
    return :initiating if initiating
    return :error if process_errors.present?

    version_status
  end

  # @return [Symbol] the key of the status's group in STATUS_GROUPS
  def status_group
    STATUS_GROUPS.find { |_group, statuses| statuses.include?(status) }.first
  end

  # @return [Boolean] true if the object's version can be opened or closed
  def version_editable?
    version_service.editable?
  end

  # Whether a user who may edit the object can edit it now: open or close its version, or, when assembly stopped with
  # a process in error, save its Draft.
  # @return [Boolean]
  def editable?
    version_editable? || assembly_stopped_with_error?
  end

  # Only checked in error, since checking calls DSA.
  # @return [Boolean] true if assembly stopped with a process in error (see Sdr::VersionService#assembly_stopped_with_error?)
  def assembly_stopped_with_error?
    status == :error && version_service.assembly_stopped_with_error?
  end

  # @return [String] the name of managing files for the object (see ManageFilesHelper)
  def manage_files_label
    @manage_files_label ||= super(version_service:)
  end

  def workflow_error_messages
    process_errors.map { |process_error| "#{process_error.process} : #{process_error.errorMessage}" }
  end

  private

  attr_reader :process_errors, :version_service, :content, :initiating

  def version_status
    return :assembling if version_service.assembling?
    return :depositing if version_service.accessioning?
    return :deposited if version_service.closed?
    # An open first version has never been deposited.
    return :registered if version_service.version == 1

    :draft
  end
end
