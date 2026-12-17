# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Search::DynamicFacetComponent, type: :component do
  let(:component) do
    described_class.new(facet_counts:, search_form:, form_field: :released_to_earthworks)
  end
  let(:search_form) { ResultsSearchForm.new(released_to_earthworks: ['today'], page: 2) }
  let(:facet_counts) do
    [SearchResults::FacetCount.new(value: 'today', count: 5),
     SearchResults::FacetCount.new(value: 'last_7_days', count: 10)]
  end

  it 'renders the facet' do
    render_inline(component)

    expect(page).to have_css('section[aria-label="Released to EarthWorks"] h3', text: 'Released to EarthWorks')

    # Add a new facet value
    item = page.find('li', text: 'Last 7 days')
    expect(item).to have_link('Last 7 days',
                              href: '/search?released_to_earthworks%5B%5D=today&released_to_earthworks%5B%5D=last_7_days') # rubocop:disable Layout/LineLength

    # Remove an existing facet value
    collection_item = page.find('li', text: 'Today')
    expect(collection_item).to have_link('Remove', href: '/search')
  end

  context 'when there are no facet counts' do
    let(:facet_counts) { [] }

    it 'does not render the component' do
      expect(component.render?).to be false
    end
  end

  context 'when date range form fields are provided' do
    let(:component) do
      described_class.new(facet_counts:, search_form:, form_field: :earliest_accessioned_date,
                          date_from_form_field: :earliest_accessioned_date_from,
                          date_to_form_field: :earliest_accessioned_date_to)
    end
    let(:search_form) { ResultsSearchForm.new(earliest_accessioned_date: ['today'], page: 2) }

    it 'renders the date range inputs' do
      render_inline(component)

      expect(page).to have_css('section[aria-label="First deposited date"]')

      expect(page).to have_field('From (YYYY-MM-DD)', type: 'text', name: 'earliest_accessioned_date_from')
      expect(page).to have_field('To (YYYY-MM-DD)', type: 'text', name: 'earliest_accessioned_date_to')
      expect(page.find_field('From (YYYY-MM-DD)')[:pattern]).to eq(Elements::Forms::DateFieldComponent::PATTERN)
      expect(page.find_field('To (YYYY-MM-DD)')[:pattern]).to eq(Elements::Forms::DateFieldComponent::PATTERN)
    end

    context 'when the search is advanced' do
      let(:search_form) { ResultsSearchForm.new(advanced: true, query: 'Miller OR octopus', projects: ['Project 1']) }

      it 'submits the date range within the advanced search and retains the query and other facets' do
        render_inline(component)

        within('form[action="/advanced_search?advanced=true"][method="get"]') do
          expect(page).to have_field('query', with: 'Miller OR octopus', type: 'hidden')
          expect(page).to have_field('projects[]', with: 'Project 1', type: 'hidden')
          expect(page).to have_field('From (YYYY-MM-DD)')
          expect(page).to have_field('To (YYYY-MM-DD)')
        end
      end
    end

    context 'when an advanced search is in the workflow status view' do
      let(:search_form) do
        WorkflowGridSearchForm.new(advanced: true, query: 'Miller OR octopus', projects: ['Project 1'])
      end

      it 'submits the date range to the workflow view with the advanced query and other facets' do
        render_inline(component)

        within('form[action="/workflow_grid"][method="get"]') do
          expect(page).to have_field('advanced', with: 'true', type: 'hidden')
          expect(page).to have_field('query', with: 'Miller OR octopus', type: 'hidden')
          expect(page).to have_field('projects[]', with: 'Project 1', type: 'hidden')
          expect(page).to have_field('From (YYYY-MM-DD)')
          expect(page).to have_field('To (YYYY-MM-DD)')
        end
      end
    end
  end

  context 'when the facet supports exclude' do
    let(:component) do
      described_class.new(facet_counts:, search_form:, form_field: :identifiers,
                          exclude_form_field: :identifiers_exclude)
    end
    let(:search_form) { ResultsSearchForm.new(identifiers: ['has_orcids'], identifiers_exclude: ['has_doi']) }
    let(:facet_counts) do
      [SearchResults::FacetCount.new(value: 'has_orcids', count: 3),
       SearchResults::FacetCount.new(value: 'has_doi', count: 2),
       SearchResults::FacetCount.new(value: 'has_barcode', count: 4)]
    end

    it 'renders exclude links for values that are neither selected nor excluded, and marks excluded values' do
      render_inline(component)

      expect(page).to have_css('section[aria-label="Identifier"]')

      barcode_item = page.find('li', text: 'Has barcode')
      expect(barcode_item).to have_link('Exclude Has barcode',
                                        href: '/search?identifiers%5B%5D=has_orcids&identifiers_exclude%5B%5D=has_doi&identifiers_exclude%5B%5D=has_barcode') # rubocop:disable Layout/LineLength

      doi_item = page.find('li', text: 'Has DOI')
      expect(doi_item).to have_css('del', text: 'Has DOI')
      expect(doi_item).to have_text('excluded')
      expect(doi_item).to have_link('Remove exclude Has DOI', href: '/search?identifiers%5B%5D=has_orcids')

      orcids_item = page.find('li', text: 'Has contributor ORCIDs')
      expect(orcids_item).to have_link('Remove Has contributor ORCIDs',
                                       href: '/search?identifiers_exclude%5B%5D=has_doi')
      expect(orcids_item).to have_no_link('Exclude Has contributor ORCIDs')
    end
  end

  context 'when a value has no objects' do
    let(:component) do
      described_class.new(facet_counts:, search_form:, form_field: :identifiers,
                          exclude_form_field: :identifiers_exclude)
    end
    let(:search_form) { ResultsSearchForm.new(identifiers: ['has_orcids'], identifiers_exclude: ['has_doi']) }
    let(:facet_counts) do
      [SearchResults::FacetCount.new(value: 'has_orcids', count: 0),
       SearchResults::FacetCount.new(value: 'has_doi', count: 0),
       SearchResults::FacetCount.new(value: 'has_barcode', count: 0)]
    end

    it 'hides the value unless it is selected or excluded' do
      render_inline(component)

      expect(page).to have_css('li', text: 'Has contributor ORCIDs')
      expect(page).to have_css('li', text: 'Has DOI')
      expect(page).to have_no_css('li', text: 'Has barcode')
    end

    context 'when no value is selected or excluded' do
      let(:search_form) { ResultsSearchForm.new }

      it 'does not render the component' do
        expect(component.render?).to be false
      end
    end

    context 'when the facet has a date range' do
      let(:component) do
        described_class.new(facet_counts:, search_form:, form_field: :registered_date,
                            date_from_form_field: :registered_date_from, date_to_form_field: :registered_date_to)
      end
      let(:search_form) { ResultsSearchForm.new }
      let(:facet_counts) { [SearchResults::FacetCount.new(value: 'today', count: 0)] }

      it 'lists the value' do
        render_inline(component)

        expect(page).to have_css('li', text: 'Today')
      end
    end
  end
end
