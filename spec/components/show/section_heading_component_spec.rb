# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Show::SectionHeadingComponent, type: :component do
  it 'renders the heading with its action' do
    render_inline(described_class.new(text: 'Identifiers')) do |component|
      component.with_action { '<a href="/edit">Edit description</a>'.html_safe }
    end

    expect(page).to have_css('div.d-flex > h2.mb-0', text: 'Identifiers')
    expect(page).to have_css('div.d-flex > h2 + a', text: 'Edit description')
  end

  it 'renders the heading without an action' do
    render_inline(described_class.new(text: 'Identifiers'))

    expect(page).to have_css('div.d-flex > h2', text: 'Identifiers')
    expect(page).to have_no_css('a')
  end
end
