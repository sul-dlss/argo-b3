# frozen_string_literal: true

module Show
  # Component for displaying a file set (resource)
  class FileSetComponent < ApplicationComponent
    with_collection_parameter :content_file_set

    # @param heading_level [Symbol] one level below the heading of the section containing the resources
    # @param separate_shelve [Boolean] provide true to show Shelve (see Contents::SeparateShelve)
    def initialize(content_file_set:, content_file_set_counter:, content_file_set_total:, classes: [], # rubocop:disable Metrics/ParameterLists
                   content_token: nil, heading_level: :h4, file_download_presenter: nil, separate_shelve: false)
      @content_file_set = content_file_set
      @counter = content_file_set_counter
      # The number of resources in the content, used to determine whether this resource can move down.
      @content_file_set_total = content_file_set_total
      @classes = classes
      # Provide content_token to make editable.
      @content_token = content_token
      @heading_level = heading_level
      # Provide file_download_presenter to render download links.
      @file_download_presenter = file_download_presenter
      @separate_shelve = separate_shelve
      super()
    end

    attr_reader :content_file_set, :counter, :heading_level

    def separate_shelve?
      @separate_shelve
    end

    delegate :file_set_type, :label, to: :content_file_set

    def index
      counter + 1
    end

    def classes
      merge_classes('file-set-card', @classes)
    end

    def editable?
      @content_token.present?
    end

    def edit_path
      edit_content_content_file_set_path(@content_token, content_file_set, counter:)
    end

    def delete_path
      content_content_file_set_path(@content_token, content_file_set)
    end

    def move_up?
      editable? && counter.positive?
    end

    def move_down?
      editable? && index < @content_file_set_total
    end

    def download_link(content_file)
      @file_download_presenter&.link(content_file:)
    end

    def move_path(direction)
      move_content_content_file_set_path(@content_token, content_file_set, direction:)
    end
  end
end
