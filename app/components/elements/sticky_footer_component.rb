# frozen_string_literal: true

module Elements
  # A button bar that stays pinned to the bottom of the window until the end of its parent is in view.
  # It must be a direct child of the element that holds the long list (e.g., the form), so that it sticks over it.
  class StickyFooterComponent < ApplicationComponent
    # @param classes [Array<String>, String] additional classes for the bar (e.g., spacing above it)
    def initialize(classes: [])
      @classes = classes
      super()
    end

    def classes
      merge_classes('sticky-footer sticky-bottom bg-body border-top p-3', @classes)
    end
  end
end
