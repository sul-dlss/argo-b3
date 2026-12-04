# frozen_string_literal: true

module Show
  # Renders a pencil that links to an APO's or agreement's edit form, from its show page (e.g., the APO's Agreement box
  # and Details tab, and the agreement's Source ID). It is enabled when the status box's Edit action is (see
  # Show::StatusComponent#editable?), and otherwise disabled (DESIGN_STANDARDS AVAIL-2).
  class EditObjectPencilComponent < ApplicationComponent
    # @param object_status_presenter [ObjectStatusPresenter]
    # @param solr_doc [SolrDocPresenter] the APO or agreement
    # @param label [String] the pencil's accessible name (e.g., "Edit agreement")
    # @param classes [String] classes for the pencil (e.g., its margin)
    def initialize(object_status_presenter:, solr_doc:, label:, classes: nil)
      @object_status_presenter = object_status_presenter
      @solr_doc = solr_doc
      @label = label
      @classes = classes
      super()
    end

    def call
      render SdrViewComponents::Elements::IconButtonLinkComponent.new(icon: :edit, label:,
                                                                      link: edit_path,
                                                                      classes:, disabled: !enabled?)
    end

    # Permission is checked first, so that users who can't edit don't trigger the DSA request of editable?.
    def enabled?
      helpers.allowed_to?(:edit?, solr_doc, with: ObjectPolicy) && object_status_presenter.editable?
    end

    private

    attr_reader :object_status_presenter, :solr_doc, :label, :classes

    def edit_path
      solr_doc.agreement? ? edit_agreement_path(solr_doc.druid) : edit_apo_path(solr_doc.druid)
    end
  end
end
