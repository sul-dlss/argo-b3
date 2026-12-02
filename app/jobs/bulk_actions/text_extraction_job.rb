# frozen_string_literal: true

module BulkActions
  # Job to start text extraction workflow for objects
  class TextExtractionJob < DruidsJob
    def perform(bulk_action:, druids:, ocr_languages: [])
      @ocr_languages = ocr_languages
      super
    end

    attr_reader :ocr_languages

    # Start text extraction for a single object
    class JobItem < BaseJobItem
      delegate :ocr_languages, to: :job

      def perform
        return unless check_update_ability?

        return failure!(message: 'Text extraction is not possible for this object') unless text_extraction.possible?

        return failure!(message: 'Object is currently assembling') if version_service.assembling?

        text_extraction.call
        # The workflow closes the version when done, depositing it.
        track_deposit(version: text_extraction.version)

        success!(message: "#{text_extraction.workflow_name} successfully started")
      end

      private

      def version_service
        @version_service ||= Sdr::VersionService.new(druid:)
      end

      def text_extraction
        @text_extraction ||= Sdr::TextExtraction.new(cocina_object, languages: ocr_languages,
                                                                    already_opened: version_service.open?)
      end
    end
  end
end
