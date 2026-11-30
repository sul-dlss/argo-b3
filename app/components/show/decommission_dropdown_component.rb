# frozen_string_literal: true

module Show
  # Component for the item page's admin-only Decommission dropdown: a form for the JIRA ticket, confirmed before
  # decommissioning (see Sdr::DecommissionService). Enabled only when the item is Deposited, so not while it has a
  # Draft or an active workflow, and not decommissioned already (governed by the Graveyard APO).
  class DecommissionDropdownComponent < ApplicationComponent
    # @param druid [String] the druid of the item
    # @param title [String] the title of the item, named by the confirmation
    # @param apo_druid [String] the druid of the item's governing APO
    # @param object_status_presenter [ObjectStatusPresenter] for the item's status
    # @param classes [String] classes for the dropdown (e.g., its spacing in Elements::ButtonListComponent)
    def initialize(druid:, title:, apo_druid:, object_status_presenter:, classes: [])
      @druid = druid
      @title = title
      @apo_druid = apo_druid
      @object_status_presenter = object_status_presenter
      @classes = classes
      super()
    end

    attr_reader :druid, :title

    def classes
      merge_classes('dropdown', @classes)
    end

    def disabled?
      unavailable_reason.present?
    end

    # @return [String, nil] why the item can't be decommissioned, if it can't
    def unavailable_reason
      return t('decommission.unavailable.decommissioned') if @apo_druid == Settings.graveyard_apo_druid

      t('decommission.unavailable.not_deposited') unless @object_status_presenter.status == :deposited
    end

    def decommission_form
      DecommissionForm.new
    end

    def toggle_data
      {
        'bs-toggle': 'dropdown',
        # Clicking in the form (e.g., its label) doesn't close the dropdown; Cancel does.
        'bs-auto-close': 'outside',
        # Fixed, so that the menu isn't clipped by the left nav.
        'bs-popper-config': { strategy: 'fixed' }.to_json,
        'dropdown-form-target': 'toggle'
      }
    end
  end
end
