# frozen_string_literal: true

module Elements
  module Navigation
    # A button in the page's content (e.g., the search results' "Bulk actions" menu) that opens a
    # MegaMenuPanelComponent of sections of links, below it and aligned to its right edge.
    # For a mega menu in the header's navigation, see MegaMenuComponent.
    class MegaMenuButtonComponent < ApplicationComponent
      renders_many :sections, Elements::Navigation::MegaMenuSectionComponent

      # @param text [String] the button's label
      def initialize(text:)
        @text = text
        super()
      end

      attr_reader :text
    end
  end
end
