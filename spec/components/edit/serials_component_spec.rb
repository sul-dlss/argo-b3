# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Edit::SerialsComponent, type: :component do
  let(:form) { ActionView::Helpers::FormBuilder.new(nil, new_item_form, vc_test_view_context, {}) }
  let(:new_item_form) { NewItemForm.new(catalog_link_part_label: 'v. 1', catalog_link_sort_key: '1') }

  it 'renders the part label and sort key fields in an expanded section' do
    render_inline(described_class.new(form:))

    expect(page).to have_css('h3 button[aria-expanded="true"]', text: 'Serials metadata')
    expect(page).to have_css('#serials-metadata.collapse.show')
    expect(page).to have_css('fieldset legend.visually-hidden', text: 'Serials metadata')
    expect(page).to have_field('Part label', type: 'text', with: 'v. 1')
    expect(page).to have_field('Sort key', type: 'text', with: '1')
  end

  context 'without a part label or sort key' do
    let(:new_item_form) { NewItemForm.new }

    it 'renders a collapsed section' do
      render_inline(described_class.new(form:))

      expect(page).to have_css('h3 button[aria-expanded="false"]', text: 'Serials metadata')
      expect(page).to have_css('#serials-metadata.collapse:not(.show)', visible: :all)
    end
  end

  context 'with only a sort key' do
    let(:new_item_form) { NewItemForm.new(catalog_link_sort_key: '1') }

    it 'renders an expanded section' do
      render_inline(described_class.new(form:))

      expect(page).to have_css('h3 button[aria-expanded="true"]', text: 'Serials metadata')
    end
  end

  context 'with an error' do
    let(:new_item_form) { NewItemForm.new }

    before { new_item_form.errors.add(:catalog_link_sort_key, 'is invalid') }

    it 'renders an expanded section' do
      render_inline(described_class.new(form:))

      expect(page).to have_css('h3 button[aria-expanded="true"]', text: 'Serials metadata')
      expect(page).to have_css('#serials-metadata.collapse.show')
    end
  end
end
