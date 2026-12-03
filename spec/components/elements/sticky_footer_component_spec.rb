# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Elements::StickyFooterComponent, type: :component do
  it 'renders the content in a labeled sticky bar' do
    render_inline(described_class.new(classes: 'mt-5')) { '<button type="submit">Save</button>'.html_safe }

    expect(page).to have_css('section.sticky-bottom.bg-body.border-top.p-3.mt-5[aria-label="Document actions"] ' \
                             '> div.container.d-flex.flex-wrap.align-items-center.gap-2 > button', text: 'Save')
  end
end
