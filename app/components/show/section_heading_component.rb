# frozen_string_literal: true

module Show
  # Renders a show page section's h2 with an optional action beside it (e.g., an edit pencil). It precedes the section's
  # table rather than sitting in its caption, since a caption may not contain controls (DESIGN_STANDARDS TABLE-3).
  class SectionHeadingComponent < ApplicationComponent
    renders_one :action

    # @param text [String] the heading text
    def initialize(text:)
      @text = text
      super()
    end

    def call
      tag.div(class: 'd-flex align-items-center gap-2 mb-3') do
        heading = render(SdrViewComponents::Elements::HeadingComponent.new(level: :h2, classes: 'mb-0', text:))
        safe_join([heading, action].compact)
      end
    end

    private

    attr_reader :text
  end
end
