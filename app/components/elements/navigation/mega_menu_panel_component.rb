# frozen_string_literal: true

module Elements
  module Navigation
    # The dropdown menu of a MegaMenuComponent or MegaMenuButtonComponent: a wide panel of sections of links, laid out
    # in columns that read row by row (one column in the collapsed navigation or on small screens).
    class MegaMenuPanelComponent < ApplicationComponent
      # @param sections [Array<MegaMenuSectionComponent>] the menu's sections
      # @param classes [String, nil] additional classes for the panel
      def initialize(sections:, classes: nil)
        @sections = sections
        @classes = classes
        super()
      end

      attr_reader :sections, :classes
    end
  end
end
