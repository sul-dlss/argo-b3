# frozen_string_literal: true

module Elements
  module Navigation
    # An item of the header's navigation: a dropdown whose menu is a MegaMenuPanelComponent of sections of links.
    # For a mega menu in the page's content, see MegaMenuButtonComponent.
    # A candidate to move into SDR View Components, alongside its DropdownMenuComponent.
    class MegaMenuComponent < ApplicationComponent
      renders_many :sections, Elements::Navigation::MegaMenuSectionComponent

      # @param text [String] the toggle's label
      def initialize(text:)
        @text = text
        super()
      end

      attr_reader :text
    end
  end
end
