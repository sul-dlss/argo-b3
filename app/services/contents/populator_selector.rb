# frozen_string_literal: true

module Contents
  # Selects the populator to use for a Content and explains the selection.
  #
  # The populator for a content type (e.g., Book for a book) may not be able to handle a particular
  # content, e.g., when the files of a book have hierarchical filepaths. In that case the fallback
  # populator is used instead, and the reasons are provided so that they can be shared with the user.
  #
  # Note that selecting a populator depends on the mime types of the binaries, so this populates the mime
  # type of any unassociated ContentFileBinary that does not yet have one. That is, calling this writes
  # to the database. Populating the mime type is idempotent, so calling this repeatedly is harmless.
  class PopulatorSelector
    # @!attribute populator_for_content_type
    #   @return [Class] the populator for the content type of the object
    # @!attribute actual_populator
    #   @return [Class] the populator to use, which is the fallback populator when there are reasons
    # @!attribute reasons
    #   @return [Array<Symbol>] the reasons that the populator for the content type is not being used;
    #     empty when it is being used
    Result = Data.define(:populator_for_content_type, :actual_populator, :reasons) do
      # @return [Boolean] true when the populator for the content type cannot be used
      def fallback_to_default_model?
        actual_populator != populator_for_content_type
      end

      # @return [Boolean] true when the content type's populator gives resources Numbered Labels (e.g., Page 1)
      def numbered_labels?
        NUMBERED_LABEL_POPULATORS.any? { |populator| populator_for_content_type <= populator }
      end
    end

    # The populators that number labels (see Populators::Base#label_for), including their subclasses (e.g., Book).
    NUMBERED_LABEL_POPULATORS = [
      Contents::Populators::Document, Contents::Populators::Image, Contents::Populators::Media,
      Contents::Populators::ThreeDimensional
    ].freeze

    # The populator for content types without a populator of their own, and for when the populator for
    # the content type cannot handle the content.
    FALLBACK_POPULATOR = Contents::Populators::FileSetPerFile

    POPULATORS_FOR_CONTENT_TYPES = {
      Cocina::Models::ObjectType.agreement => Contents::Populators::Agreement,
      Cocina::Models::ObjectType.book => Contents::Populators::Book,
      Cocina::Models::ObjectType.document => Contents::Populators::Document,
      Cocina::Models::ObjectType.image => Contents::Populators::Image,
      Cocina::Models::ObjectType.map => Contents::Populators::Image,
      Cocina::Models::ObjectType.media => Contents::Populators::Media,
      Cocina::Models::ObjectType.geo => Contents::Populators::Geo,
      Cocina::Models::ObjectType.three_dimensional => Contents::Populators::ThreeDimensional,
      Cocina::Models::ObjectType.object => Contents::Populators::ObjectType,
      Cocina::Models::ObjectType.webarchive_binary => Contents::Populators::WebarchiveBinary
    }.freeze

    # The populators that can be selected, keyed by their demodulized name (e.g., FileSetPerFile).
    POPULATORS_BY_NAME = [FALLBACK_POPULATOR, *POPULATORS_FOR_CONTENT_TYPES.values]
                         .index_by { |populator| populator.name.demodulize }.freeze

    def self.call(...)
      new(...).call
    end

    # @param [Content] content
    # @param [Cocina::Models::DROWithMetadata] cocina_object
    # @param [String, nil] content_type the selected content type, which may not have been saved yet;
    #   when blank, the content type of the cocina object is used
    def initialize(content:, cocina_object:, content_type: nil)
      @content = content
      @cocina_object = cocina_object
      @content_type = content_type.presence || cocina_object.type
    end

    # @return [Result] the selected populator and why it was selected
    def call
      update_mime_types_for_unassociated!

      reasons = populator_for_content_type.disqualifying_reasons(content:, cocina_object:)
      Result.new(populator_for_content_type:,
                 actual_populator: reasons.any? ? FALLBACK_POPULATOR : populator_for_content_type,
                 reasons:)
    end

    private

    attr_reader :content, :cocina_object, :content_type

    def populator_for_content_type
      POPULATORS_FOR_CONTENT_TYPES.fetch(content_type, FALLBACK_POPULATOR)
    end

    # A mime type is needed both for selecting a populator and for performing the structuring.
    # The association is reset afterwards so that a populator does not decide whether it can handle the
    # content from binaries that were loaded before their mime types were populated.
    def update_mime_types_for_unassociated!
      content.content_file_binaries.unassociated.find_each do |content_file_binary|
        Contents::Analyzer.call(content_file_binary:, mime_type_only: true)
      end
      content.content_file_binaries.reset
    end
  end
end
