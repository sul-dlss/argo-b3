# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AggregateReports::TotalsComponent, type: :component do
  let(:component) { described_class.new(totals:) }
  let(:totals) do
    Searchers::AggregateReportTotals::Totals.new(file_count: 12_345, shelved_file_count: 6_789,
                                                 preserved_size: 1_610_612_736)
  end

  it 'renders the totals, with the size readable, without links' do
    render_inline(component)

    expect(page.all('.show-box').map { |box| [box.find('h4').text, box.find('p').text] })
      .to eq([['Total files', '12,345'], ['Total shelved files', '6,789'], ['Total preserved size', '1.5 GB']])
    expect(page).to have_no_link
  end
end
