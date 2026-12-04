# frozen_string_literal: true

module Elements
  module Navigation
    # A dropdown whose menu is a wide panel of sections of links, laid out in columns that read row by row (one column
    # in the collapsed navigation or on small screens).
    # The :nav variant is an item of the header's navigation; the :button variant is a button in the page's content
    # (e.g., the search results' "Bulk actions" menu), whose panel opens below it, aligned to its right edge.
    # A candidate to move into SDR View Components, alongside its DropdownMenuComponent.
    class MegaMenuComponent < ApplicationComponent
      renders_many :sections, Elements::Navigation::MegaMenuSectionComponent

      VARIANTS = %i[nav button].freeze

      # @param text [String] the toggle's label
      # @param variant [Symbol] :nav or :button
      def initialize(text:, variant: :nav)
        raise ArgumentError, "Invalid variant: #{variant}" unless VARIANTS.include?(variant)

        @text = text
        @variant = variant
        super()
      end

      attr_reader :text

      def nav?
        @variant == :nav
      end
    end
  end
end
