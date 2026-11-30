# frozen_string_literal: true

module Show
  # A Show::BoxComponent for a Show::CompactBoxRowComponent, with less padding and a smaller heading.
  class CompactBoxComponent < BoxComponent
    def body_classes = 'p-2'

    def heading_classes(*base)
      merge_classes(*base, 'fs-6 fw-bold')
    end
  end
end
