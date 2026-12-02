# frozen_string_literal: true

require 'rails_helper'

RSpec::Matchers.define_negated_matcher :not_match, :match

RSpec.describe Elements::Forms::DateFieldComponent, type: :component do
  let(:filter_form) { EventsFilterForm.new(from: '2026-04-01') }
  let(:form) { ActionView::Helpers::FormBuilder.new(:events_filter_form, filter_form, vc_test_view_context, {}) }

  it 'renders a labeled text field with the format as help text and a pattern' do
    render_inline(described_class.new(form:, field_name: :from, label_text: 'Date from', container_classes: 'col-md-3'))

    expect(page).to have_css('div.col-md-3 label[for="events_filter_form_from"]', text: 'Date from')
    input = page.find('input#events_filter_form_from')
    expect(input[:type]).to eq('text')
    expect(input[:value]).to eq('2026-04-01')
    expect(input[:pattern]).to eq(described_class::PATTERN)
    expect(input[:'aria-describedby']).to eq('events_filter_form_from_help')
    expect(page).to have_css('#events_filter_form_from_help', text: 'Format: YYYY-MM-DD')
  end

  it 'connects the date picker, with a Bootstrap calendar icon for its button' do
    render_inline(described_class.new(form:, field_name: :from, label_text: 'Date from'))

    expect(page).to have_css('div[data-controller="date-picker"][data-date-picker-format-value="YYYY-MM-DD"]')
    expect(page).to have_css('input#events_filter_form_from[data-date-picker-target="input"]')
    expect(rendered_content).to match(/<template data-date-picker-target="icon">\s*<i class="bi bi-calendar3"/)
  end

  describe 'PATTERN' do
    # Browsers anchor the pattern attribute to the whole value.
    let(:regex) { /\A(?:#{described_class::PATTERN})\z/o }

    let(:dates) { %w[2026-01-01 2026-12-31 1999-09-30] }
    let(:non_dates) { %w[2026-1-01 01/15/2026 2026-13-01 2026-00-10 2026-01-32 2026-01-15T10:30] }

    it 'matches dates' do
      expect(dates).to all(match(regex))
    end

    it 'does not match other formats or out of range months and days' do
      expect(non_dates).to all(not_match(regex))
    end
  end
end
