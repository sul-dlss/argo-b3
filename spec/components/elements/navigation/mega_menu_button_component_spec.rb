# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Elements::Navigation::MegaMenuButtonComponent, type: :component do
  it 'renders a button outside the navigation, with a panel of sections aligned to its right edge' do
    render_inline(described_class.new(text: 'My menu')) do |menu|
      menu.with_section(label: 'First section', heading_level: :h3) do |section|
        section.with_link(label: 'First', link: '/workflow_grid')
      end
      menu.with_section(label: 'Second section', heading_level: :h3) do |section|
        section.with_link(label: 'Second', link: '/report')
      end
    end

    expect(page).to have_no_css('.nav-item')
    expect(page).to have_css('div.dropdown button.btn.btn-outline-primary.dropdown-toggle[data-bs-toggle="dropdown"]',
                             exact_text: 'My menu')
    expect(page).to have_css('.dropdown-menu.mega-menu-panel.dropdown-menu-end.mega-menu-button-panel .row .col',
                             count: 2)
    expect(page).to have_css('h3', exact_text: 'First section')
    expect(page).to have_link('Second', href: '/report')
  end
end
