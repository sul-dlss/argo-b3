# frozen_string_literal: true

module MultiItemDeposit
  # Renders the settings of a submitted Multi-Item Deposit in two label / value tables: the deposit options, and the
  # counts and dates. It reads the MID Item Deposits and owner loaded with the deposit.
  class SettingsComponent < ApplicationComponent
    # The ABBYY identifiers of the OCR languages (see LanguageSelectorComponent), mapped to their display labels.
    OCR_LANGUAGE_LABELS = LanguageSelectorComponent::ABBYY_LANGUAGES.index_by { |language| language.gsub(/[ ()]/, '') }
                                                                    .freeze

    # @param multi_item_deposit_action [MultiItemDepositAction] with its MID Item Deposits and user loaded
    # @param file_count [Integer] the number of files discovered for the MID Item Deposits
    def initialize(multi_item_deposit_action:, file_count:)
      @multi_item_deposit_action = multi_item_deposit_action
      @file_count = file_count
      super()
    end

    attr_reader :multi_item_deposit_action

    delegate :version_description, to: :multi_item_deposit_action

    # @return [String, nil] the display names of the content types, in manifest order (e.g., "Book, image")
    def content_types
      content_type_values.map { |content_type| ContentTypeSupport.display_name(content_type) }
                         .join(', ').upcase_first.presence
    end

    def file_location
      return multi_item_deposit_action.mount_path unless multi_item_deposit_action.file_location_globus?

      value(:globus, path: multi_item_deposit_action.globus_path)
    end

    def structural_metadata_csv
      case multi_item_deposit_action.structural_metadata_csv_source
      when 'upload'
        value(:uploaded, filename: multi_item_deposit_action.structural_metadata_csv_filename)
      when 'mount'
        value(:from_file_location)
      else
        value(:answer_no)
      end
    end

    # The structural metadata CSV sets each file's publish and preserve settings.
    def publish_preserve
      return value(:not_applicable) if multi_item_deposit_action.structural_metadata_csv_source

      value(multi_item_deposit_action.publish_preserve_all? ? :publish_preserve_all : :default_by_file_type)
    end

    def ocr
      return value(:not_applicable) unless applicable?(ocr_content_types)
      return value(:answer_no) unless multi_item_deposit_action.perform_ocr?

      multi_item_deposit_action.ocr_languages.map { |language| OCR_LANGUAGE_LABELS.fetch(language, language) }
                               .join(', ').presence || value(:answer_yes)
    end

    def captions_transcripts
      return value(:not_applicable) unless applicable?(speech_to_text_content_types)

      value(multi_item_deposit_action.perform_speech_to_text? ? :answer_yes : :answer_no)
    end

    def item_count
      helpers.number_with_delimiter(item_deposit_actions.size)
    end

    def total_file_count
      helpers.number_with_delimiter(@file_count)
    end

    def total_size
      helpers.number_to_human_size(multi_item_deposit_action.size)
    end

    def started_by
      multi_item_deposit_action.user.sunetid
    end

    def started_at
      helpers.format_datetime(multi_item_deposit_action.created_at)
    end

    # Submitted once Deposit Initiation has started every Item Deposit.
    def submitted_at
      helpers.format_datetime(multi_item_deposit_action.initiating_deposit_completed_at)
    end

    def updated_at
      helpers.format_datetime(multi_item_deposit_action.updated_at)
    end

    private

    def value(key, **)
      t("multi_item_deposit.settings.values.#{key}", **)
    end

    # In Ruby rather than with the model's queries (e.g., MultiItemDepositAction#ocr_applicable?), since the
    # MID Item Deposits are loaded.
    def item_deposit_actions
      multi_item_deposit_action.item_deposit_actions
    end

    # @return [Array<String>] e.g., ['book', 'image']
    def content_type_values
      @content_type_values ||= item_deposit_actions.filter_map(&:content_type).uniq
    end

    def applicable?(applicable_content_types)
      content_type_values.intersect?(applicable_content_types)
    end

    def ocr_content_types
      MultiItemDepositAction::OCR_CONTENT_TYPES
    end

    def speech_to_text_content_types
      Sdr::TextExtraction.speech_to_text_types.map { |type| UriSupport.last(uri: type) }
    end
  end
end
