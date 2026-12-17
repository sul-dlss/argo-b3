# frozen_string_literal: true

# Model for the structure (content) of an object
#
# Note that when a Content is marked as immutable, it means that the content
# reflects the actual content for the specific version of the cocina object identified by the lock.
# Lock is an attribute of this model and records the lock (ETAG) of the cocina object.
# When Content is marked as not immutable, it means that the content is being
# updated, e.g., as part of managing files, and may have deviated from the actual content.
# Manage files, each Multi-Item Deposit, and the Import structural metadata bulk action each edit their own mutable
# Content (see purpose), so none of them can change or discard another's.
class Content < ApplicationRecord
  has_many :content_file_sets, -> { order(:position) }, inverse_of: :content, dependent: :destroy
  has_many :content_files, through: :content_file_sets
  has_many :content_file_binaries, inverse_of: :content, dependent: :destroy

  scope :with_structural_associations, -> { includes(content_file_sets: { content_files: :content_file_binary }) }
  # The query for not busy?
  scope :not_busy, lambda {
    where.not(staging_state: 'staging').where.not(mount_state: 'discovering')
         .where.not(structuring_state: 'structuring')
  }

  # Who edits a mutable Content. Only manage files' mutable Content is unique for a lock, since an object may be in
  # several Multi-Item Deposits. An immutable Content keeps the purpose of the mutable Content it was staged from.
  enum :purpose, { manage_files: 'manage_files', multi_item_deposit: 'multi_item_deposit',
                   structural_import: 'structural_import' }, suffix: true, validate: true

  # The steps of managing files, in order. Agreements have no item details step.
  enum :step, { details: 'details', files: 'files', structure: 'structure', deposit: 'deposit' }, suffix: true,
                                                                                                  validate: true

  # @param cocina_object [Cocina::Models::DROWithMetadata] the Cocina object
  # @return [Content, nil] manage files' mutable Content for the object's current lock
  def self.mutable_for(cocina_object)
    find_by(druid: cocina_object.externalIdentifier, lock: cocina_object.lock, immutable: false,
            purpose: 'manage_files')
  end

  # A Multi-Item Deposit's failed staging is retried from manage files (by saving or depositing again), as for any
  # staging failure, so manage files takes over its Content for the object's current lock. The failed Deposit supersedes
  # manage files' own Content for the lock, which is replaced unless it is busy.
  # @param cocina_object [Cocina::Models::DROWithMetadata] the Cocina object
  # @return [Content, nil] the Content taken over, which is now manage files'
  def self.take_over_failed_staging!(cocina_object)
    druid = cocina_object.externalIdentifier
    lock = cocina_object.lock
    failed_content = find_by(druid:, lock:, immutable: false, purpose: 'multi_item_deposit',
                             staging_state: 'staging_failed')
    return if failed_content.nil? || mutable_for(cocina_object)&.busy?

    transaction do
      where(druid:, lock:, immutable: false, purpose: 'manage_files').destroy_all
      failed_content.update!(purpose: 'manage_files')
    end
    failed_content
  end

  # Changes to the object (e.g., saving it elsewhere) are refused while a background job may change the lock or
  # structure of manage files' Content, or while any of the object's Contents (e.g., a Multi-Item Deposit's) is
  # staging, since staging updates the object.
  # @param druid [String] the druid of the object
  # @param content [Content, nil] manage files' mutable Content for the object
  def self.busy_for?(druid:, content:)
    content&.busy? || staging?(druid:)
  end

  # Only one staging runs per object at a time, since each staging updates the object from its own Content.
  # @param druid [String] the druid of the object
  # @param except [Content, nil] a Content to ignore (e.g., the one about to be staged)
  # @return [Boolean] true if any of the object's Contents is staging
  def self.staging?(druid:, except: nil)
    where(druid:).where.not(id: except&.id).with_staging_state(:staging).exists?
  end

  # Accessioning reads these from its context to decide whether to start OCR or speech to text.
  # Only the text extraction for the content type is requested, since the content type may have changed since
  # the settings were saved.
  # @param content_type [String] the cocina type URI of the object being accessioned
  # @return [Hash] the workflow context to start accessioning with
  def self.workflow_context(content_type:, perform_ocr:, ocr_languages:, perform_speech_to_text:)
    if perform_ocr && Sdr::TextExtraction.ocr_type?(content_type)
      { runOCR: true, ocrLanguages: ocr_languages }
    elsif perform_speech_to_text && Sdr::TextExtraction.speech_to_text_type?(content_type)
      { runSpeechToText: true }
    else
      {}
    end
  end

  # Staging changes the lock and immutability of the Content being staged, so this is not scoped by either.
  # @param druid [String] the druid of the object
  # @return [Content, nil] the most recently updated Content for the druid that is staging or failed staging
  def self.latest_staging_activity(druid:)
    where(druid:).with_staging_states(:staging, :staging_failed).order(updated_at: :desc).first
  end

  # @param druids [Array<String>]
  # @return [Hash<String, Content>] the latest_staging_activity for each druid that has one, keyed by druid
  def self.latest_staging_activities(druids:)
    where(druid: druids).with_staging_states(:staging, :staging_failed).order(:updated_at).index_by(&:druid)
  end

  # Called once the object or its draft is gone from SDR, so a failure is reported rather than raised.
  # Only manage files' mutable Content is deleted; a Multi-Item Deposit's Content for the object is left to report at
  # Deposit Initiation that the object changed.
  # @param druid [String] the druid of the object
  def self.delete_mutable_and_staged_files(druid:)
    where(druid:, immutable: false, purpose: 'manage_files').destroy_all
    StagingSupport.delete_staged_files(druid:)
  rescue StandardError => e
    Rails.logger.error(e.full_message)
    Honeybadger.notify(e, context: { druid: })
  end

  # Staging supersedes staging failures for other Contents for the druid (e.g., one for an earlier lock), and retries
  # the staging of a Deposit whose staging failed.
  # @param stage_files_options [Hash] additional keyword arguments for StageFilesJob#perform
  def start_staging!(user:, **stage_files_options)
    clear_other_staging_failures!
    staging_started!
    TrackedDeposit.staging_retried!(druid:)
    StageFilesJob.perform_later(content: self, user:, **stage_files_options)
  end

  # @param content_type [String] the cocina type URI of the object being accessioned
  # @return [Hash] the workflow context to start accessioning with these text extraction settings
  def workflow_context(content_type:)
    self.class.workflow_context(content_type:, perform_ocr:, ocr_languages:, perform_speech_to_text:)
  end

  # Memoized, since several populators and views may ask for the same Content.
  # @return [Boolean] true if any of the binaries have hierarchical filepaths (e.g., folder1/image1.tif)
  def hierarchical_filepaths?
    return @hierarchical_filepaths if defined?(@hierarchical_filepaths)

    @hierarchical_filepaths = content_file_binaries.where('cardinality(path_parts) > 0').exists?
  end

  # A background job may change the lock or the structure of a Content that is busy, so changes are refused.
  def busy?
    staging? || discovering? || structuring?
  end

  # @param append [Boolean] whether to add the unassociated files to the existing resources rather than replacing them
  def start_structuring!(append:)
    structuring_started!
    StructureFilesJob.perform_later(content: self, append:)
  end

  # Staging is retried by starting staging again from staging_failed.
  state_machine :staging_state, initial: :staging_not_in_progress do
    event :staging_started do
      transition %i[staging_not_in_progress staging_failed] => :staging
    end

    event :staging_completed do
      transition staging: :staging_not_in_progress
    end

    event :staging_errored do
      transition staging: :staging_failed
    end

    event :staging_failure_cleared do
      transition staging_failed: :staging_not_in_progress
    end
  end

  state_machine :mount_state, initial: :discovery_not_in_progress do
    event :discovery_started do
      transition discovery_not_in_progress: :discovering
    end

    event :discovery_completed do
      transition discovering: :discovery_not_in_progress
    end
  end

  # Structured and structuring_failed are kept until the result has been shown (see structuring_result_shown).
  state_machine :structuring_state, initial: :structuring_not_in_progress do
    event :structuring_started do
      transition %i[structuring_not_in_progress structured structuring_failed] => :structuring
    end

    event :structuring_completed do
      transition structuring: :structured
    end

    event :structuring_errored do
      transition structuring: :structuring_failed
    end

    event :structuring_result_shown do
      transition %i[structured structuring_failed] => :structuring_not_in_progress
    end
  end

  private

  def clear_other_staging_failures!
    Content.where(druid:).where.not(id:).with_staging_state(:staging_failed).find_each(&:staging_failure_cleared!)
  end
end
