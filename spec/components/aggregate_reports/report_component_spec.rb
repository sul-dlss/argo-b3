# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AggregateReports::ReportComponent, type: :component do
  let(:component) { described_class.new(sections:, search_form:, source:, object_count: 1_234) }
  let(:sections) { AggregateReports::Sections.for(%w[apo totals]) }
  let(:search_form) { ResultsSearchForm.new(query: 'maps') }
  let(:source) { 'results' }

  it 'renders the object count and the source' do
    render_inline(component)

    expect(page).to have_css('h2', text: 'Report for 1,234 objects')
    expect(page).to have_css('p', text: 'Last search: "maps"')
  end

  it 'renders a heading and a frame for each section, loading the section for the search' do
    render_inline(component)

    expect(page.all('h3').map(&:text)).to eq(%w[APO Totals])
    expect(page).to have_css('turbo-frame#aggregate-report-apo[target="_top"]' \
                             '[src="/aggregate_report/sections/apo?search%5Bquery%5D=maps"]')
    expect(page).to have_css('turbo-frame#aggregate-report-totals', text: 'Loading Totals...')
  end

  context 'with a druid list as the source' do
    let(:source) { 'druids' }
    let(:search_form) { ResultsSearchForm.new(druid_list_ids: [create(:druid_list).id.to_s]) }

    it 'describes the druid list' do
      render_inline(component)

      expect(page).to have_css('p', text: 'Druid list of 2 druids')
    end
  end

  context 'with all objects as the source' do
    let(:source) { 'all' }
    let(:search_form) { ResultsSearchForm.new }

    it 'describes the source as all objects' do
      render_inline(component)

      expect(page).to have_css('p', text: 'All objects')
    end
  end
end
