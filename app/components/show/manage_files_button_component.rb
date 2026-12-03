# frozen_string_literal: true

module Show
  # Component for the show page's manage files buttons, which link to managing files only when enabled.
  class ManageFilesButtonComponent < ApplicationComponent
    # @param object_status_presenter [ObjectStatusPresenter]
    # @param solr_doc [SolrDocPresenter]
    # @param variant [Symbol] :button, or :pencil for the content type pencil
    # @param classes [String] classes for the button or pencil (e.g., its margin)
    def initialize(object_status_presenter:, solr_doc:, variant: :button, classes: nil)
      @object_status_presenter = object_status_presenter
      @solr_doc = solr_doc
      @variant = variant
      @classes = classes
      super()
    end

    def label
      pencil? ? t('show.overview.edit_content_type') : object_status_presenter.manage_files_label
    end

    def enabled?
      solr_doc.object_type_with_content? && object_status_presenter.editable? &&
        helpers.allowed_to?(:edit?, solr_doc, with: ObjectPolicy)
    end

    def path
      open_on = pencil? ? Contents::ManageFilesFlow::OPEN_ON_FIRST : Contents::ManageFilesFlow::OPEN_ON_FILES
      edit_content_path(solr_doc.druid, open_on:)
    end

    attr_reader :classes

    def pencil?
      variant == :pencil
    end

    private

    attr_reader :object_status_presenter, :solr_doc, :variant
  end
end
