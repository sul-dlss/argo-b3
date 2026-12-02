# frozen_string_literal: true

# Model for a Multi-Item Deposit: a user-run deposit of many Items, carried out in steps.
# A step is complete when its *_completed_at is set (by its state machine's transition);
# failures are recorded on the ItemDepositActions.
class MultiItemDepositAction < ApplicationRecord
  include Settleable
  include MultiItemDepositDisplayStatus

  belongs_to :user
  has_many :item_deposit_actions, dependent: :destroy
  has_many :tracked_deposits, through: :item_deposit_actions
  has_many :noticed_events, as: :record, dependent: :destroy, class_name: 'Noticed::Event'
  # The additional recipients of its settled Notifications, chosen by its owner at Deposit Initiation.
  has_many :multi_item_deposit_recipients, dependent: :delete_all
  has_many :recipients, through: :multi_item_deposit_recipients, source: :user

  # Item Deposit content types are stored as the last segment of the cocina type URI.
  OCR_CONTENT_TYPES = Sdr::TextExtraction::OCR_TYPES.map { |type| UriSupport.last(uri: type) }.freeze
  STRUCTURAL_METADATA_CSV_REQUIRED_CONTENT_TYPES = [UriSupport.last(uri: Cocina::Models::ObjectType.media)].freeze
  STRUCTURAL_METADATA_CSV_FILENAME = 'structural_metadata.csv'

  # Submitted Multi-Item Deposits that Deposit Initiation has finished starting, and that still notify when they
  # settle, since no settled email has gone out.
  scope :awaiting_settled_email,
        -> { submitted_step.where(settled_email_sent_at: nil).where.not(initiating_deposit_completed_at: nil) }

  enum :file_location, { globus: 'globus', mount: 'mount' }, prefix: true, validate: true
  enum :step, { discovery: 'discovery', structure: 'structure', deposit: 'deposit', submitted: 'submitted' },
       suffix: true, validate: true
  enum :manifest_source, { mount: 'mount', upload: 'upload' }, prefix: true, validate: true
  enum :structural_metadata_csv_source, { mount: 'mount', upload: 'upload' }, prefix: true,
                                                                              validate: { allow_nil: true }

  # Discovery has completed and found no errors, so the deposit can proceed to the structure step.
  def discovery_succeeded?
    discovery_completed_at.present? && item_deposit_actions.with_discovery_errors.none?
  end

  # Item Deposits without a Content (e.g., with discovery errors) are omitted, since they have no files.
  # @return [ActiveRecord::Relation<ItemDepositAction>] in manifest order
  def item_deposit_actions_with_content
    item_deposit_actions.where.not(content_id: nil).includes(:content).order(:manifest_line_number)
  end

  # Structuring has completed and found no errors, so the deposit can proceed to the deposit step.
  def structuring_succeeded?
    structuring_completed_at.present? && item_deposit_actions.with_structure_errors.none?
  end

  # @return [Boolean] whether any Item Deposit has a content type that can be OCRed
  def ocr_applicable?
    item_deposit_actions.exists?(content_type: OCR_CONTENT_TYPES)
  end

  # @return [Boolean] whether any Item Deposit has a content type that speech to text can run on
  def speech_to_text_applicable?
    item_deposit_actions.exists?(content_type: self.class.speech_to_text_content_types)
  end

  # @return [Array<String>] the MID Item Deposit content types that speech to text can run on
  def self.speech_to_text_content_types
    Sdr::TextExtraction.speech_to_text_types.map { |type| UriSupport.last(uri: type) }
  end

  # @return [Boolean] whether any Item Deposit has a content type that can only be structured from a CSV
  def structural_metadata_csv_required?
    item_deposit_actions.exists?(content_type: STRUCTURAL_METADATA_CSV_REQUIRED_CONTENT_TYPES)
  end

  # @return [Boolean] whether every Item Deposit is an initial version
  def all_initial_versions?
    !item_deposit_actions.exists?(initial_version: [false, nil])
  end

  # A deposit can be discarded until it is submitted, but not while a step's jobs are running, since they would fail
  # once it is gone. Nothing has been changed in SDR before it is submitted.
  # @return [Boolean] whether the deposit can be discarded
  def discardable?
    !submitted_step? && !discovering? && !structuring? && !initiating_depositing?
  end

  # Destroys the deposit and its Item Deposits, along with their Contents (the files discovered for each item).
  # A Content discovered before Multi-Item Deposits had their own Contents is kept, since it is manage files'.
  def discard!
    transaction do
      Content.multi_item_deposit_purpose.where(id: item_deposit_actions.select(:content_id)).find_each(&:destroy!)
      destroy!
    end
  end

  # @return [String, nil] the directory the files are in: the mount path, or the Globus directory on the local
  #   Globus mount
  def files_path
    file_location_globus? ? globus_directory&.local_path : mount_path.presence
  end

  # @return [String, nil] the path of the structural metadata CSV at the root of the files path, if it exists
  def mount_structural_metadata_csv_path
    return if files_path.nil?

    path = File.join(files_path, STRUCTURAL_METADATA_CSV_FILENAME)
    path if File.file?(path)
  end

  # @return [GlobusDirectory, nil] the Globus directory created for transferring files, if any
  def globus_directory
    GlobusDirectory.new(path: globus_path, user:) if globus_path.present?
  end

  # Creates the Globus directory for transferring files, unless already created (e.g., a double submit).
  # @return [Boolean] true if the directory exists; false if Globus returned an error
  def create_globus_directory!
    return true if globus_path.present?

    new_globus_directory = GlobusDirectory.for_multi_item_deposit(user:)
    return false unless new_globus_directory.create

    update!(globus_path: new_globus_directory.path)
  end

  state_machine :discovery_state, initial: :discovery_not_in_progress do
    event :discovery_started do
      transition discovery_not_in_progress: :discovering
    end

    event :discovery_completed do
      transition discovering: :discovery_not_in_progress
    end

    before_transition on: :discovery_started do |multi_item_deposit_action|
      multi_item_deposit_action.assign_attributes(discovery_started_at: Time.current, discovery_completed_at: nil)
    end

    before_transition on: :discovery_completed do |multi_item_deposit_action|
      multi_item_deposit_action.discovery_completed_at = Time.current
    end
  end

  state_machine :structuring_state, initial: :structuring_not_in_progress do
    event :structuring_started do
      transition structuring_not_in_progress: :structuring
    end

    event :structuring_completed do
      transition structuring: :structuring_not_in_progress
    end

    before_transition on: :structuring_started do |multi_item_deposit_action|
      multi_item_deposit_action.assign_attributes(structuring_started_at: Time.current, structuring_completed_at: nil)
    end

    before_transition on: :structuring_completed do |multi_item_deposit_action|
      multi_item_deposit_action.structuring_completed_at = Time.current
    end
  end

  state_machine :initiating_deposit_state, initial: :initiating_deposit_not_in_progress do
    event :initiating_deposit_started do
      transition initiating_deposit_not_in_progress: :initiating_depositing
    end

    event :initiating_deposit_completed do
      transition initiating_depositing: :initiating_deposit_not_in_progress
    end

    before_transition on: :initiating_deposit_started do |multi_item_deposit_action|
      multi_item_deposit_action.assign_attributes(initiating_deposit_started_at: Time.current,
                                                  initiating_deposit_completed_at: nil)
    end

    before_transition on: :initiating_deposit_completed do |multi_item_deposit_action|
      multi_item_deposit_action.initiating_deposit_completed_at = Time.current
    end
  end

  # @return [Array<User>] the owner, followed by the additional recipients, for its settled Notifications
  def notified_users
    [user, *recipients]
  end

  # @param user [User]
  # @return [Boolean] whether the user is one of the additional recipients
  def recipient?(user)
    multi_item_deposit_recipients.exists?(user_id: user.id)
  end

  def name
    name = "Multi-item deposit #{id}"
    return name if description.blank?

    "#{name}: #{description}"
  end
end
