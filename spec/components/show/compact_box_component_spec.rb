# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Show::CompactBoxComponent, type: :component do
  it 'renders the heading at the given level and yielded content within the box' do
    render_inline(described_class.new(heading: '# of errors', heading_level: :h4, classes: 'text-danger')) { '3' }

    expect(page).to have_css('.card.text-danger h4.card-title', text: '# of errors')
    expect(page).to have_css('.card-body', text: '3')
  end
end
