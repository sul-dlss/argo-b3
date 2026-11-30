# frozen_string_literal: true

# Job that copies files to staging, generates fixities, determines mimetype,
# updates the object, and optionally accessions.
class StageFilesJob < ApplicationJob
  queue_as :background

  # @param [Content] content the content whose files should be staged
  # @param [User] user the user initiating the staging
  # @param [Boolean] accession whether to close the version and accession after staging
  # @param [Boolean] notify whether to notify the user (with toasts) when staging completes or fails
  # @param [String] staging_location where to stage, unless files are already staged elsewhere or the object stages to
  #   the assembly location (see StagingSupport.stages_to_assembly?)
  # @param [String] lane_id the lane for assembly / accessioning
  # @param [Boolean] new_user_version whether accessioning creates a new User Version (see
  #   Sdr::Repository::NEW_USER_VERSION_CONTEXT)
  def perform(content:, user:, accession: false, notify: true, staging_location: Settings.staging_location, # rubocop:disable Metrics/ParameterLists
              lane_id: 'high', new_user_version: false)
    @content = Content.with_structural_associations.find(content.id) # Pre-fetching for efficiency.
    @user = user
    @notify = notify
    @staging_location = resolve_staging_location(staging_location)
    set_hb_context

    check_lock! # Check cocina lock version and raise if optimistic lock problem
    Contents::ExternalIdentifierMinter.call(content:) # Mint external identifiers for new files/filesets
    analyze! # Generate digests, size, and mimetypes
    stage! # Copy to staging
    updated_cocina_object = update_sdr!(content:)
    accession!(content:, cocina_object: updated_cocina_object, lane_id:, new_user_version:) if accession
    content.staging_completed!

    perform_broadcast
  rescue StandardError => e
    handle_failure(error: e, content:, user:, notify:, accession:)
  end

  attr_reader :content, :user, :notify, :staging_location

  delegate :druid, to: :content

  def cocina_object
    @cocina_object ||= Sdr::Repository.find(druid:)
  end

  def stageable_content_file_binaries
    content.content_file_binaries
           # Binaries that are not part of the structure are not deposited, so they are not staged.
           # This shouldn't happen, but just in case.
           .associated
           .where(file_location: %w[attached mount globus])
           .includes(file_attachment: :blob)
  end

  # Geo and web archive seed files go to the assembly location, where their assembly reads them. Otherwise, already
  # staged files win, since assembly reads only the first location with the druid's files.
  def resolve_staging_location(staging_location)
    unless StagingSupport.stages_to_assembly?(cocina_object)
      return StagingSupport.staged_location(druid:) || staging_location
    end

    StagingSupport.move_to_assembly(druid:)
    StagingSupport.location_for(cocina_object:)
  end

  def check_lock!
    return if content.lock == cocina_object.lock

    raise "Lock mismatch for #{druid}. Content: #{content.lock}. Cocina object: #{cocina_object.lock}"
  end

  # The Content follows the object to its new lock right away, so that a later failure leaves a mutable Content
  # to retry with.
  def update_sdr!(content:)
    Sdr::Repository.update(
      cocina_object: CocinaObjectMutators::StructuralMutator.call(cocina_object:, content:),
      user_name: user.sunetid
    ).tap do |updated_cocina_object|
      content.update!(lock: updated_cocina_object.lock)
      # A stopped assembly may have left files of its own (e.g., gisAssemblyWF's metadata) for its retried process.
      delete_unreferenced_staged_files! unless Sdr::VersionService.new(druid:).assembly_stopped_with_error?
    end
  end

  # The Content becomes immutable only once accessioning has started, so that it stays mutable if accessioning fails.
  def accession!(content:, cocina_object:, lane_id:, new_user_version:)
    context = content.workflow_context(content_type: cocina_object.type)
    context = context.merge(Sdr::Repository::NEW_USER_VERSION_CONTEXT) if new_user_version
    Sdr::Repository.accession(cocina_object:, user_name: user.sunetid, lane_id:, context:)
    make_immutable!(content:, lock: cocina_object.lock)
  end

  # An unchanged structure leaves the lock unchanged, so this Content supersedes the existing immutable Content.
  def make_immutable!(content:, lock:)
    Content.transaction do
      Content.where(druid:, lock:, immutable: true).where.not(id: content.id).find_each(&:destroy!)
      content.update!(lock:, immutable: true)
    end
  end

  def analyze!
    stageable_content_file_binaries.find_each do |content_file_binary|
      Contents::Analyzer.call(content_file_binary:)
    end
  end

  def stage!
    stageable_content_file_binaries.find_each do |content_file_binary|
      filepath = content_file_binary.filepath_on_disk
      staging_filepath = StagingSupport.staging_filepath(druid:, filepath: content_file_binary.filepath,
                                                         staging_location:)
      create_directory(staging_filepath)
      FileUtils.cp filepath, staging_filepath
      content_file_binary.file_location_stage!
    end
    # Before SDR is updated, so that a failure leaves the cocina object unchanged.
    Contents::StacksStager.call(content:, staging_location:, version: cocina_object.version)
  end

  # Files deleted while managing files keep their staged copies until the cocina object no longer references them.
  def delete_unreferenced_staged_files!
    StagingSupport.delete_staged_files_except(druid:, staging_location:,
                                              filepaths: content.content_file_binaries.pluck(:filepath))
  end

  def create_directory(filepath)
    FileUtils.mkdir_p File.dirname(filepath)
  end

  def perform_broadcast
    Turbo::StreamsChannel.broadcast_refresh_to('objects', druid)
    return unless notify

    broadcast_toast(title: I18n.t('edit.items.new.toasts.staging_completed'), user:, disappearing: true)
  end

  # Uses the arguments passed to #perform, since the failure may have happened before they were assigned.
  def handle_failure(error:, content:, user:, notify:, accession:)
    Rails.logger.error(error.full_message)
    Honeybadger.notify(error)

    # Discards any unsaved changes from the failure, so that recording it does not fail again.
    content.reload
    content.staging_errored! if content.staging?
    Turbo::StreamsChannel.broadcast_refresh_to('objects', content.druid)
    report_failure(druid: content.druid, error:, user:, notify:, accession:)
  end

  def report_failure(druid:, error:, user:, notify:, accession:)
    # A Multi-Item Deposit stages its MID Item Deposits without notifying; the failure counts toward its settling.
    return record_item_deposit_staging_failure(druid:) if accession && !notify
    return unless notify
    return if accession && notify_deposit_failed(druid:, error:)

    broadcast_toast(title: I18n.t('edit.items.new.toasts.staging_failed'), text: staging_failed_text(error:),
                    user:, disappearing: false, variant: :red)
  end

  # A Single-Object Deposit whose staging failed is In Error, so its depositing user gets a Deposit failed
  # Notification in place of the staging failed toast.
  # @return [Boolean] true if notified; false if the Deposit isn't tracked, is a MID Item Deposit, or notifying failed
  def notify_deposit_failed(druid:, error:)
    tracked_deposit = TrackedDeposit.latest_for(druid:)
    return false unless tracked_deposit

    tracked_deposit.staging_failed!(
      title: Searchers::TitlesByDruid.call(druids: [druid])[druid],
      error_summary: I18n.t('notifiers.deposit_failed.staging_failed', reason: staging_failed_text(error:))
    )
  rescue StandardError => e
    Rails.logger.error(e.full_message)
    Honeybadger.notify(e, context: { druid: })
    false
  end

  def record_item_deposit_staging_failure(druid:)
    tracked_deposit = TrackedDeposit.latest_for(druid:)
    tracked_deposit.staging_failed! if tracked_deposit&.item_deposit_action_id
  rescue StandardError => e
    Rails.logger.error(e.full_message)
    Honeybadger.notify(e, context: { druid: })
  end

  def staging_failed_text(error:)
    if error.is_a?(Contents::StacksStager::Error)
      return I18n.t('edit.items.new.toasts.stacks_staging_failed_text', filepaths: error.filepaths.join(', '),
                                                                        email: Settings.support_email)
    end

    if error.is_a?(Contents::StacksStager::PreservationNotFoundError)
      return I18n.t('edit.items.new.toasts.preservation_not_found_text', email: Settings.support_email)
    end

    I18n.t('edit.items.new.toasts.staging_failed_text', email: Settings.support_email)
  end

  def set_hb_context
    Honeybadger.context(content: content.id, druid:, staging_location:)
  end
end
