# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Edit::AccessAndEmbargoComponent, type: :component do
  let(:component) { described_class.new(form:) }
  let(:form) { ActionView::Helpers::FormBuilder.new(:item, new_item_form, vc_test_view_context, {}) }
  let(:new_item_form) { NewItemForm.new }

  it 'renders the embargo toggle' do
    render_inline(component)

    expect(page).to have_field('Without embargo', type: 'radio')
    expect(page).to have_field('With embargo', type: 'radio')
  end

  it 'renders the embargo release date field' do
    render_inline(component)

    field = page.find_field('When will this embargo end?', type: 'text', name: 'item[embargo_release_date]')
    expect(page).to have_css("##{field['aria-describedby']}", text: 'YYYY-MM-DD')
    expect(field[:pattern]).to be_nil
  end

  context 'with an embargo release date' do
    let(:new_item_form) { NewItemForm.new(with_embargo: true, embargo_release_date: '2027-03-15') }

    it 'renders the release date as a date' do
      render_inline(component)

      expect(page).to have_field('When will this embargo end?', type: 'text', with: '2027-03-15')
    end
  end

  context 'with an embargo release date that is not a date in YYYY-MM-DD format' do
    let(:new_item_form) { NewItemForm.new(with_embargo: true, embargo_release_date: '2027/03/15').tap(&:validate) }

    it 'renders the date as typed' do
      render_inline(component)

      expect(page).to have_field('When will this embargo end?', with: '2027/03/15')
    end
  end

  context 'with an embargo release date saved as midnight UTC' do
    let(:new_item_form) { NewItemForm.new(with_embargo: true, embargo_release_date: '2027-03-15T00:00:00Z') }

    it 'renders the date that was entered' do
      render_inline(component)

      expect(page).to have_field('When will this embargo end?', type: 'text', with: '2027-03-15')
    end
  end

  it 'renders the access rights for each embargo state' do
    render_inline(component)

    expect(page).to have_select('View access', name: 'item[access_view]', count: 2)
    expect(page).to have_select('View access', name: 'item[embargo_view]', count: 1)
  end

  it 'renders the object access as during the embargo and the embargo access as once the embargo ends' do
    render_inline(component)

    expect(page).to have_css('fieldset:has(> legend:contains("Access settings during embargo")) ' \
                             'select[name="item[access_view]"]')
    expect(page).to have_css('fieldset:has(> legend:contains("Access settings once embargo ends")) ' \
                             'select[name="item[embargo_view]"]')
  end

  it 'renders the targets that the toggle Stimulus controller expects' do
    render_inline(component)

    expect(page).to have_css('[data-controller="toggle overwrite-file-access"]')
    expect(page).to have_css('input[data-toggle-target="radio"][data-toggle-section="without-embargo"]')
    expect(page).to have_css('input[data-toggle-target="radio"][data-toggle-section="with-embargo"]')
    expect(page).to have_css('[data-toggle-target="section"][data-toggle-section="without-embargo"]')
    expect(page).to have_css('[data-toggle-target="section"][data-toggle-section="with-embargo"]')
  end

  it 'does not render the overwrite file access checkbox' do
    render_inline(component)

    expect(page).to have_no_field('Overwrite file-level rights')
  end

  context 'when showing the overwrite file access checkbox' do
    let(:component) { described_class.new(form:, overwrite_file_access: true) }
    let(:form) { ActionView::Helpers::FormBuilder.new(:item, edit_item_form, vc_test_view_context, {}) }
    let(:edit_item_form) { EditItemForm.build_from_cocina_object(build(:dro_with_metadata)) }

    it 'renders the checkbox, checked, for the overwrite-file-access Stimulus controller' do
      render_inline(component)

      expect(page).to have_field('Overwrite file-level rights', type: 'checkbox', checked: true,
                                                                name: 'item[overwrite_file_access]')
      expect(page).to have_css('input[data-overwrite-file-access-target="checkbox"]')
      expect(page).to have_text('When the access settings change, apply them to every file.')
    end
  end

  it 'renders the toggle label visibly, outside of a collapsible section' do
    render_inline(component)

    expect(page).to have_css('label:not(.visually-hidden)', text: 'Access settings')
    expect(page).to have_no_css('.collapsible-section')
  end

  context 'when collapsible' do
    let(:component) { described_class.new(form:, collapsible: true) }

    it 'renders the fields in a collapsed section headed Access settings, with the toggle label visually hidden' do
      render_inline(component)

      expect(page).to have_css('h3 button.collapsible-section-toggle.collapsed[aria-expanded="false"]',
                               text: 'Access settings')
      expect(page).to have_css('.collapse:not(.show) label.visually-hidden', text: 'Access settings', visible: :all)
      expect(page).to have_field('Without embargo', type: 'radio', visible: :all)
    end

    context 'when an access field has an error' do
      before { new_item_form.errors.add(:embargo_release_date, :blank) }

      it 'renders the section expanded' do
        render_inline(component)

        expect(page).to have_css('h3 button.collapsible-section-toggle[aria-expanded="true"]', text: 'Access settings')
        expect(page).to have_css('.collapse.show')
      end
    end

    context 'when another field has an error' do
      before { new_item_form.errors.add(:content_type, :blank) }

      it 'renders the section collapsed' do
        render_inline(component)

        expect(page).to have_css('button.collapsible-section-toggle[aria-expanded="false"]')
      end
    end
  end

  context 'when showing APO defaults' do
    let(:component) { described_class.new(form:, apo_defaults: true) }

    it 'shows APO defaults for the access without embargo and once the embargo ends, but not during the embargo' do
      render_inline(component)

      expect(page).to have_css('fieldset:has(> legend:contains("Access settings without embargo")) ' \
                               '[data-apo-defaults-group="without_embargo"] select[name="item[access_view]"]')
      expect(page).to have_css('fieldset:has(> legend:contains("Access settings once embargo ends")) ' \
                               '[data-apo-defaults-group="embargo_ends"] select[name="item[embargo_view]"]')
      expect(page).to have_no_css('fieldset:has(> legend:contains("Access settings during embargo")) ' \
                                  '[data-apo-defaults-group]')
    end
  end

  context 'when not showing APO defaults' do
    it 'does not render the apo-defaults targets' do
      render_inline(component)

      expect(page).to have_no_css('[data-apo-defaults-target]', visible: :all)
    end
  end
end
