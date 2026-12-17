# frozen_string_literal: true

# Concern for a form that edits, and may deposit, an object with content (files): depositing requires the
# object's structure to be valid for its content type and its mutable Content to have no unsaved changes.
# Validate with the :deposit context when depositing.
#
# Requires previous_cocina_object and mutated_cocina_object, as provided by CocinaModels::Dro.
module ContentDepositFormConcern
  extend ActiveSupport::Concern
  include EditCocinaObjectFormConcern
  include ManageFilesHelper

  included do
    # Only depositing requires the structure to be valid for the content type.
    validate :structure_valid_for_content_type, on: :deposit
    # Depositing deposits the structure as last staged, so it would discard unsaved changes.
    validate :content_is_saved, on: :deposit

    # The object's mutable Content, if any; not an attribute so that setting it does not make the form dirty.
    attr_accessor :content
  end

  # Saving is refused while the content is busy or another Content for the object is staging (see Content.busy_for?).
  def content_busy?
    Content.busy_for?(druid: previous_cocina_object.externalIdentifier, content:)
  end

  private

  def workflow_context
    content&.workflow_context(content_type:) || {}
  end

  # Keeps the content on the object's current lock, so that editing continues on it. Any item details chosen while
  # managing files are cleared once the object has changed, so that saving them would not overwrite this edit.
  def rebase_content_lock
    return unless content&.persisted?

    Contents::ItemDetails.new(content:).clear! if content.lock != previous_cocina_object.lock
    content.update!(lock: previous_cocina_object.lock)
  end

  # Depositing deposits the cocina structure, not the mutable Content, so the immutable Content is validated
  # against the object as edited (since the form may change its content type and access), and with the text
  # extraction the deposit requests. The saved access and content type are passed since saving applies changes to them
  # to the files (e.g., Overwrite File Access).
  # Skipped when the edited object cannot be built, since the invalid fields have their own errors.
  def structure_valid_for_content_type
    immutable_content = Contents::Builder.find_or_create(cocina_object: previous_cocina_object)
    result = Contents::Validator.call(content: immutable_content, cocina_object: mutated_cocina_object,
                                      saved_access: previous_cocina_object.access,
                                      saved_content_type: previous_cocina_object.type, workflow_context:)
    return if result.valid?

    invalid_content_messages(result).each { |message| errors.add(:content, message) }
  rescue Cocina::Models::ValidationError
    nil
  end

  # The existing text error is shown itself, since manage files shows it only when its saved text extraction
  # settings request text extraction; the other errors are shown in manage files.
  def invalid_content_messages(result)
    existing_text_message = I18n.t('errors.existing_text')
    other_errors = result.errors - [existing_text_message]
    [].tap do |messages|
      messages << I18n.t('edit.items.fields.content.validations.invalid') if other_errors.any?
      messages << existing_text_message if result.errors.include?(existing_text_message)
    end
  end

  def content_is_saved
    return unless Contents::UnsavedChanges.call(content:, cocina_object: previous_cocina_object)

    errors.add(:content, I18n.t('edit.items.fields.content.validations.unsaved',
                                manage_files: manage_files_label(version_service:)))
  end
end
