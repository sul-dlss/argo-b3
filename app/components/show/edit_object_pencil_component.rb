# frozen_string_literal: true

module Show
  # Renders a pencil that links to an APO's, agreement's, or collection's edit form, from its show page (e.g., the APO's
  # Agreement box and Details tab, the agreement's Source ID, and the collection's APO and rights). It is enabled when
  # the status box's Edit action is (see Show::StatusComponent#editable?), and otherwise disabled (DESIGN_STANDARDS
  # AVAIL-2).
  class EditObjectPencilComponent < ApplicationComponent
    # @param object_status_presenter [ObjectStatusPresenter]
    # @param solr_doc [SolrDocPresenter] the APO, agreement, or collection
    # @param label [String] the pencil's accessible name (e.g., "Edit agreement")
    # @param classes [String] classes for the pencil (e.g., its margin)
    # @param tab [Symbol, nil] the collection edit form's tab to open on (e.g., :rights); its first tab if nil
    def initialize(object_status_presenter:, solr_doc:, label:, classes: nil, tab: nil)
      @object_status_presenter = object_status_presenter
      @solr_doc = solr_doc
      @label = label
      @classes = classes
      @tab = tab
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

    attr_reader :object_status_presenter, :solr_doc, :label, :classes, :tab

    def edit_path
      return edit_agreement_path(solr_doc.druid) if solr_doc.agreement?
      return edit_collection_path(solr_doc.druid, tab:) if solr_doc.collection?

      edit_apo_path(solr_doc.druid)
    end
  end
end
