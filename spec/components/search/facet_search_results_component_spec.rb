# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Search::FacetSearchResultsComponent, type: :component do
  let(:component) do
    described_class.new(facet_counts:, limit: 2, search_form: ResultsSearchForm.new(query: 'test'),
                        facet_config: Search::Facets::TICKETS)
  end

  def facet_count(value)
    SearchResults::FacetCount.new(value:, count: 1)
  end

  context 'when nothing matches' do
    let(:facet_counts) { [] }

    it 'renders only a message row, which is not an option and is hidden from screen readers' do
      render_inline(component)

      expect(page).to have_no_css('[role="option"]')
      expect(page).to have_css('li.list-group-item.text-body-secondary[aria-hidden="true"]',
                               count: 1, exact_text: 'No matching tickets')
    end
  end

  context 'when there are as many matches as the limit' do
    let(:facet_counts) { [facet_count('TESTREQ-1'), facet_count('TESTREQ-2')] }

    it 'renders the suggestions without a message' do
      render_inline(component)

      expect(page.all('li').pluck('data-autocomplete-value')).to eq(%w[TESTREQ-1 TESTREQ-2])
      expect(page).to have_no_css('li[aria-hidden]')
    end
  end

  context 'when there are more matches than the limit' do
    let(:facet_counts) { [facet_count('TESTREQ-1'), facet_count('TESTREQ-2'), facet_count('TESTREQ-3')] }

    it 'renders the first suggestions, then says matches are cut off' do
      render_inline(component)

      items = page.all('li')
      expect(items.pluck('data-autocomplete-value')).to eq(['TESTREQ-1', 'TESTREQ-2', nil])
      expect(items.last).to have_text('Showing the first 2 matches.', exact: true)
      expect(items.last['aria-hidden']).to eq('true')
      expect(items.last['role']).to be_nil
    end
  end
end
