# frozen_string_literal: true

module Elements
  module Navigation
    # A section of links in a MegaMenuComponent or MegaMenuButtonComponent, with a heading; a featured section stands
    # out from the others.
    class MegaMenuSectionComponent < ApplicationComponent
      # A link to the current page is marked for assistive technology only.
      renders_many :links, lambda { |label:, link:, data: {}|
        current = helpers.current_page?(link)
        SdrViewComponents::Elements::Navigation::DropdownLinkComponent.new(
          label:, link:,
          classes: class_names('fw-bold' => featured?), data:,
          aria: { current: current ? 'page' : nil }
        )
      }

      # @param heading_level [Symbol, nil] the level of the section's heading element (e.g., :h3), for a menu in the
      #   page's content; without one, the heading is a role="heading" span, as in the header
      def initialize(label:, featured: false, heading_level: nil)
        @label = label
        @featured = featured
        @heading_level = heading_level
        super()
      end

      attr_reader :label, :heading_level

      def featured?
        @featured
      end
    end
  end
end
