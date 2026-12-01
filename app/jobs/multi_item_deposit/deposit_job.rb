# frozen_string_literal: true

module MultiItemDeposit
  # Deposit for a Multi-Item Deposit: checks that each object can still be deposited, recording deposit errors.
  # If there are none, the deposit is submitted and each Item Deposit is deposited: a version is opened as necessary
  # and its mutable Content is staged to the assembly location for accessioning.
  class DepositJob < ApplicationJob
    include ActionPolicy::Behaviour

    queue_as :real_time

    authorize :user
    authorize :permission_scope

    # @param multi_item_deposit_action [MultiItemDepositAction]
    # @param effective_groups [Array<String>] the requesting user's authorization workgroups
    def perform(multi_item_deposit_action:, effective_groups:)
      @multi_item_deposit_action = multi_item_deposit_action
      @effective_groups = effective_groups

      return unless can_deposit_all?

      multi_item_deposit_action.update!(step: :submitted)
      item_deposit_actions.each { |item_deposit_action| deposit(item_deposit_action) }
      multi_item_deposit_action.initiating_deposit_completed!
      broadcast_toast(title: message(:toasts, :started), user:)
    end

    private

    attr_reader :multi_item_deposit_action, :effective_groups

    delegate :user, :version_description, to: :multi_item_deposit_action

    # @return [Boolean] true if every object can be deposited; otherwise, initiating the deposit is completed
    #   so the user can review the errors
    def can_deposit_all?
      item_deposit_actions.each { |item_deposit_action| check(item_deposit_action) }
      return true unless deposit_errors?

      complete_with_errors
      false
    rescue StandardError => e
      handle_error(e)
      false
    end

    def check(item_deposit_action)
      item_deposit_action.deposit_errors = []
      error_key = error_key_for(item_deposit_action)
      item_deposit_action.deposit_errors << message(:errors, error_key) if error_key
      item_deposit_action.save!
    end

    # @return [Symbol, nil] the first failed check
    def error_key_for(item_deposit_action)
      cocina_object = cocina_objects[item_deposit_action.druid]
      status = statuses[item_deposit_action.druid]
      return :object_not_found if cocina_object.nil? || status.nil?
      return :not_authorized unless update_allowed?(cocina_object)
      return :content_busy if Content.staging?(druid: item_deposit_action.druid)
      return :object_changed unless content_current?(item_deposit_action.content, cocina_object:)
      return :unsaved_changes if unsaved_changes?(cocina_object)

      version_error_key(status)
    end

    # Whichever deposit of the object is first changes its lock, so the others' Contents are no longer current. A
    # Content that isn't the Multi-Item Deposit's own was discovered before Multi-Item Deposits had their own Contents
    # (when it was shared with manage files), so it may have been changed since discovery.
    def content_current?(content, cocina_object:)
      content&.multi_item_deposit_purpose? && LockSupport.same?(content.lock, cocina_object.lock)
    end

    # Manage files' Content has the lock as find returns it, so it is matched with the bare lock from find_all.
    def unsaved_changes?(cocina_object)
      manage_files_content = Content.where(druid: cocina_object.externalIdentifier, immutable: false,
                                           purpose: 'manage_files')
                                    .find { |content| LockSupport.same?(content.lock, cocina_object.lock) }
      Contents::UnsavedChanges.call(content: manage_files_content, cocina_object:)
    end

    def version_error_key(status)
      if status.open?
        :not_closeable unless status.closeable?
      else
        :not_openable unless status.openable?
      end
    end

    def deposit_errors?
      item_deposit_actions.any? { |item_deposit_action| item_deposit_action.deposit_errors.any? }
    end

    def complete_with_errors
      multi_item_deposit_action.initiating_deposit_completed!
      notify_errors
    end

    def notify_errors
      error_count = multi_item_deposit_action.item_deposit_actions.with_deposit_errors.count
      deliver_notification(MultiItemDepositInitiationErrorsNotifier, recipient: user,
                                                                     record: multi_item_deposit_action,
                                                                     name: multi_item_deposit_action.name,
                                                                     error_count:)
    end

    # A failure (a Deposit start failure) is recorded on the Item Deposit, so that the other Item Deposits are still
    # deposited. Each Item Deposit that is started is tracked, so that its outcome counts toward the Multi-Item
    # Deposit's settling. It is tracked before staging starts, so that a staging failure is recorded on it.
    def deposit(item_deposit_action)
      content = item_deposit_action.content
      opened_cocina_object = open_version(druid: item_deposit_action.druid)
      content.update!(lock: opened_cocina_object&.lock || content.lock, **text_extraction_settings(item_deposit_action))
      track(item_deposit_action, version: opened_cocina_object&.version)
      # A batch of items goes in the default lane, leaving the high lane for single deposits.
      content.start_staging!(user:, accession: true, notify: false, staging_location: Settings.assembly_location,
                             lane_id: 'default')
    rescue StandardError => e
      handle_deposit_error(e, item_deposit_action:)
    end

    # @param version [Integer, nil] the opened version, or nil to track the open version
    def track(item_deposit_action, version:)
      druid = item_deposit_action.druid
      TrackedDeposit.track!(druid:, version: version || statuses[druid].version, user:, item_deposit_action:)
    end

    # The description of an already open version is left as is.
    # @return [Cocina::Models::DROWithMetadata, nil] the object with the opened version, if a version was opened
    def open_version(druid:)
      return if statuses[druid].open?

      Sdr::VersionService.open(druid:, description: version_description, opening_user_name: user.sunetid)
    end

    # Each Item Deposit gets only the text extraction settings for its own content type.
    def text_extraction_settings(item_deposit_action)
      content_type = Cocina::Models::ObjectType[item_deposit_action.content_type]
      settings = { perform_ocr: false, ocr_languages: [], perform_speech_to_text: false }
      if Sdr::TextExtraction.ocr_type?(content_type)
        settings.merge(multi_item_deposit_action.slice(:perform_ocr, :ocr_languages).symbolize_keys)
      elsif Sdr::TextExtraction.speech_to_text_type?(content_type)
        settings.merge(perform_speech_to_text: multi_item_deposit_action.perform_speech_to_text)
      else
        settings
      end
    end

    def handle_deposit_error(error, item_deposit_action:)
      Rails.logger.error(error.full_message)
      Honeybadger.notify(error)
      # A Deposit start failure is In Error without a Tracked Deposit (e.g., if staging could not be started).
      item_deposit_action.transaction do
        TrackedDeposit.where(item_deposit_action:).destroy_all
        item_deposit_action.update!(deposit_errors: [message(:errors, :deposit_failed)])
      end
    end

    # Returns the user to the deposit step, since checking fails before anything is deposited.
    def handle_error(error)
      Rails.logger.error(error.full_message)
      Honeybadger.notify(error)
      # Adding a deposit error to each ItemDepositAction.
      multi_item_deposit_action.item_deposit_actions.update_all(deposit_errors: [message(:errors, :unexpected)]) # rubocop:disable Rails/SkipsModelValidations
      multi_item_deposit_action.reload.step = :deposit
      complete_with_errors
    end

    def update_allowed?(cocina_object)
      Current.set(effective_groups:) do
        allowed_to?(:update?, cocina_object, with: ObjectPolicy)
      end
    end

    # Shared by every Item Deposit's check, so permissions are looked up once.
    def permission_scope
      @permission_scope ||= Permissions::UserScope.new(groups: effective_groups)
    end

    def item_deposit_actions
      @item_deposit_actions ||= multi_item_deposit_action.item_deposit_actions.includes(:content).to_a
    end

    def druids
      item_deposit_actions.map(&:druid)
    end

    # @return [Hash<String, Cocina::Models::DROWithMetadata>] the objects, keyed by druid
    def cocina_objects
      @cocina_objects ||= Sdr::Repository.find_all(druids:)
    end

    # @return [Hash<String, Dor::Services::Client::ObjectVersion::VersionStatus>] the version statuses, keyed by druid
    def statuses
      @statuses ||= Sdr::VersionService.statuses(druids:)
    end

    def message(kind, key)
      I18n.t(key, scope: [:multi_item_deposit, :deposit, kind])
    end
  end
end
