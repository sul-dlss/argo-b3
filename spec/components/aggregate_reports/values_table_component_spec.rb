# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AggregateReports::ValuesTableComponent, type: :component do
  let(:component) { described_class.new(section: AggregateReports::Sections.find('apo'), rows:) }
  let(:rows) do
    [
      AggregateReports::Row.new(label: 'University Archives', count: 1_234,
                                search_form: ResultsSearchForm.new(admin_policy_druids: ['druid:bc123df4567'])),
      AggregateReports::Row.new(label: 'No value', count: 5,
                                search_form: ResultsSearchForm.new(admin_policy_druids: ['_missing_value']))
    ]
  end

  it 'renders a table of values and object counts, named for the section' do
    render_inline(component)

    expect(page).to have_css('table[aria-label="APO"]')
    expect(page.all('thead th').map { |header| header.text.strip }).to eq(%w[Value Objects])
    expect(page.all('tbody tr').map { |row| row.all('td').map(&:text) })
      .to eq([['University Archives', '1,234'], ['No value', '5']])
  end

  it 'links each value, not its count, to a search for its objects' do
    render_inline(component)

    expect(page).to have_link('University Archives', href: '/search?admin_policy_druids%5B%5D=druid%3Abc123df4567')
    expect(page).to have_link('No value', href: '/search?admin_policy_druids%5B%5D=_missing_value')
    expect(page).to have_no_link('1,234')
  end

  context 'without rows' do
    let(:rows) { [] }

    it 'says there are no values' do
      render_inline(component)

      expect(page).to have_text('No values.')
    end
  end
end
