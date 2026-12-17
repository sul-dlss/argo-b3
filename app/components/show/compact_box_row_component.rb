# frozen_string_literal: true

module Show
  # Lays out a row of small, fixed-width boxes (e.g., the Multi-Item Deposit summaries) with centered text from the
  # left edge, wrapping as needed (see show.scss). Each child element is a .show-box holding a Show::CompactBoxComponent.
  class CompactBoxRowComponent < ApplicationComponent
    # @param classes [Array<String>, String] additional classes for the row (e.g., margins)
    # @param options [Hash] additional HTML attributes for the row (e.g., id, role)
    def initialize(classes: [], **options)
      @classes = classes
      @options = options
      super()
    end

    def call
      tag.div(content, class: merge_classes('box-row-compact d-flex flex-wrap column-gap-5 row-gap-3',
                                            'text-center text-break', *Array(@classes)), **@options)
    end
  end
end
