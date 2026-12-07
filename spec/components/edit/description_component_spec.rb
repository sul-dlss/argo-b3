# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Edit::DescriptionComponent, type: :component do
  let(:component) { described_class.new(form:, druid_token: 'abc123') }
  let(:form) { ActionView::Helpers::FormBuilder.new(:item, edit_item_form, vc_test_view_context, {}) }
  let(:edit_item_form) { EditItemForm.new(catalog_record_id: 'in11403803', catalog_link_refresh: true) }

  it 'renders the description fields' do
    render_inline(component)

    expect(page).to have_field('FOLIO Instance HRID', type: 'text', with: 'in11403803')
    expect(page).to have_field('Refresh on deposit', type: 'checkbox', checked: true)
    expect(page).to have_css('fieldset legend', text: 'Additional FOLIO Instance HRIDs')
    expect(page).to have_field('Barcode', type: 'text')
    expect(page).to have_css('fieldset legend', text: 'Serials metadata', visible: :all)
    expect(page).to have_field('item[description_csv_file]', type: 'file')
    expect(page).to have_css('[data-controller="disable-when-checked"]')
    expect(page).to have_text('once you click "Save as draft."')
  end

  it 'groups the FOLIO fields in a fieldset, with the spreadsheet field outside it' do
    render_inline(component)

    fieldset = page.find(:fieldset, 'FOLIO information')
    expect(fieldset).to have_field('FOLIO Instance HRID')
    expect(fieldset).to have_css('.alert-info', text: 'If checked, this item will be refreshed every time')
    expect(fieldset).to have_field('Refresh on deposit')
    expect(fieldset).to have_css('fieldset legend', text: 'Serials metadata', visible: :all)
    expect(fieldset).to have_css('fieldset legend', text: 'Additional FOLIO Instance HRIDs')
    expect(fieldset).to have_field('Barcode')
    expect(fieldset).to have_no_field('Upload description spreadsheet')
    expect(page).to have_css('[data-controller="disable-when-checked"] > fieldset + .my-field input[type="file"]')
  end

  it 'renders the FOLIO Instance HRID and Barcode labels at regular weight' do
    render_inline(component)

    expect(page.find('label[for="item_catalog_record_id"]')[:class]).not_to include('fw-bold')
    expect(page.find('label[for="item_barcode"]')[:class]).not_to include('fw-bold')
  end

  it 'renders the serials section directly after the refresh on deposit checkbox' do
    render_inline(component)

    expect(page).to have_css('.form-check:has(input[name="item[catalog_link_refresh]"]) + section.collapsible-section',
                             text: 'Serials metadata')
  end

  it 'renders the FOLIO information fieldset first, without a top margin' do
    render_inline(component)

    expect(page.find(:fieldset, 'FOLIO information')[:class]).to include('mt-0')
  end

  it 'does not render the Source ID field' do
    render_inline(component)

    expect(page).to have_no_field('item[source_id]')
  end

  context 'with the Source ID field' do
    let(:component) { described_class.new(form:, druid_token: 'abc123', source_id_field: true) }
    let(:edit_item_form) { EditItemForm.new(source_id: 'sul:123', catalog_record_id: 'in11403803') }

    it 'renders the Source ID field before the FOLIO information fieldset, which keeps its top margin' do
      render_inline(component)

      expect(page).to have_field('Source ID', type: 'text', with: 'sul:123')
      expect(page.find('label[for="item_source_id"]')[:class]).to include('fw-bold')
      expect(page).to have_css('div:has(> input[name="item[source_id]"]) + ' \
                               '[data-controller="disable-when-checked"] > fieldset')
      expect(page.find(:fieldset, 'FOLIO information')[:class]).not_to include('mt-0')
    end
  end

  context 'without the item fields' do
    let(:component) { described_class.new(form:, druid_token: 'abc123', item_fields: false) }
    let(:form) { ActionView::Helpers::FormBuilder.new(:collection, edit_collection_form, vc_test_view_context, {}) }
    let(:edit_collection_form) { EditCollectionForm.new(catalog_record_id: 'in11403803') }

    it 'renders the description fields without barcode, serials, or the draft note' do
      render_inline(component)

      expect(page).to have_field('FOLIO Instance HRID', type: 'text', with: 'in11403803')
      expect(page).to have_field('Refresh on deposit', type: 'checkbox', checked: false)
      expect(page).to have_css('fieldset legend', text: 'Additional FOLIO Instance HRIDs')
      expect(page).to have_field('collection[description_csv_file]', type: 'file')
      expect(page).to have_no_field('Barcode')
      expect(page).to have_no_css('fieldset legend', text: 'Serials metadata', visible: :all)
      expect(page).to have_no_text('Save as draft')
      expect(page).to have_css('.alert-info', text: 'If checked, this collection will be refreshed every time')
    end
  end
end
