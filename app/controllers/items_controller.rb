# frozen_string_literal: true

# Controller for items (DRO)
class ItemsController < ApplicationController
  include ApoOptionsConcern
  include EditCocinaObjectConcern
  include RegisterCancelConcern
  include RegistrationSettingsConcern
  include TokenConcern
  include SingleObjectDepositConcern

  # Matches ObjectsController so its descriptive CSV download accepts the druid token.
  self.token_purpose = 'show'

  edit_form EditItemForm

  # Values for submit buttons
  DRAFT_VALUE = 'draft'
  DRAFT_TO_ADD_FILES_VALUE = 'add_files'
  DEPOSIT_VALUE = 'deposit'
  EDIT_TAB_NAMES = %i[description rights deposit].freeze

  # The form is prefilled with the settings of the from_druid item, if given, which the user must be able to
  # register with.
  def new
    authorize! with: ItemPolicy
    authorize! registration_settings, to: :create?, with: ItemPolicy if registration_settings

    @new_item_form = NewItemForm.new(registration_settings&.new_item_form_attributes || {})
    @cancel_path = register_cancel_path
    @apply_apo_defaults_on_connect = apply_apo_defaults_on_new?

    set_apo_and_collection_options(form: @new_item_form)
  end

  # Renders the form for editing an item.
  # A tab param (description, rights, or deposit) opens the form on that tab; otherwise it opens on description.
  # @return [void]
  def edit
    authorize! @cocina_object, with: ObjectPolicy
    return redirect_not_editable unless version_service.draft_editable?

    @edit_item_form = prefilled_edit_form
    set_edit_view
  end

  def create
    @new_item_form = NewItemForm.new(new_item_form_params)
    authorize! @new_item_form, with: ItemPolicy

    if @new_item_form.valid?
      @new_item_form.create!(user_name: current_user.sunetid)
      flash[:toast] = t('edit.items.new.toasts.register')
      redirect_to create_redirect_path
    else
      @cancel_path = root_path
      @apply_apo_defaults_on_connect = false
      set_apo_and_collection_options(form: @new_item_form)
      render :new, status: :unprocessable_content
    end
  end

  def update # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
    authorize! @cocina_object, with: ObjectPolicy
    return redirect_not_editable unless version_service.draft_editable?

    @edit_item_form = submitted_edit_form
    return redirect_stale if @edit_item_form.stale?
    return redirect_assembly_stopped_with_error if deposit? && version_service.assembly_stopped_with_error?

    # The mutable Content holds the OCR settings and must follow the object to its new lock.
    @edit_item_form.content = Content.mutable_for(@cocina_object)
    return redirect_content_busy if @edit_item_form.content_busy?

    authorize! @edit_item_form, to: :add_to_collections?, with: ItemPolicy
    authorize! @edit_item_form, to: :update_apo?, with: ItemPolicy
    return render_invalid_edit unless @edit_item_form.valid?(deposit? ? :deposit : nil)

    @edit_item_form.save!(user_name: current_user.sunetid, accession: deposit?)
    # Saving may have opened a new version, so track the version the form deposited.
    if deposit?
      track_single_object_deposit!(druid: @druid, version: @edit_item_form.previous_cocina_object.version,
                                   recipients: @edit_item_form.recipients)
    end
    redirect_updated
  end

  private

  def new_item_form_params
    NewItemForm.params_from(params, required: true)
  end

  def deposit?
    params[:commit] == DEPOSIT_VALUE
  end

  def redirect_updated
    toast_key = deposit? ? 'deposited' : 'updated'
    redirect_to update_redirect_path, flash: { toast: t("edit.items.edit.toasts.#{toast_key}") }
  end

  def update_redirect_path
    params[:commit] == DRAFT_TO_ADD_FILES_VALUE ? manage_files_first_step_path(@druid) : object_path(@druid)
  end

  def set_edit_view
    @title = CocinaSupport.title(@cocina_object)
    # Computed once, since every pane's footer renders the discard or purge button.
    @draft_actions_presenter = DraftActionsPresenter.new(cocina_version: @cocina_object.version, version_service:)
    @druid_token = generate_token(@druid)
    @active_tab_name = edit_tab_name
    set_apo_and_collection_options(form: @edit_item_form)
    @recipient_options = @edit_item_form.recipient_options
  end

  # Any other tab param (e.g., details, from before the Item details tab was removed) opens on description.
  def edit_tab_name
    EDIT_TAB_NAMES.find { |tab_name| tab_name.to_s == params[:tab] } || :description
  end

  def set_apo_and_collection_options(form:)
    @apo_options = apo_options(current_apo_druid: form.previous_cocina_object&.administrative&.hasAdminPolicy)
    # Only the selected collections are options, since other options are loaded as the user types.
    druids = form.collection_druids
    @collection_options = Searchers::TitlesByDruid.call(druids:).map { |druid, title| [title, druid] }
  end

  def create_redirect_path
    if params[:commit] == DRAFT_TO_ADD_FILES_VALUE
      manage_files_first_step_path(@new_item_form.druid)
    else
      object_path(@new_item_form.druid)
    end
  end
end
