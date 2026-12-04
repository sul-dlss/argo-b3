# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Search::ConfiguredFacetComponent, type: :component do
  let(:component) { described_class.new(facet_config:, facet_counts:, search_form:) }

  let(:search_form) { ResultsSearchForm.new }
  let(:facet_counts) { instance_double(SearchResults::FacetCounts, page: 1, total_pages: 2, any?: true) }

  before do
    allow(facet_counts).to receive(:each).and_yield(facet_count)
    allow(facet_counts).to receive(:to_ary).and_return([facet_count])
  end

  context 'with an :or facet' do
    let(:facet_config) { Search::Facets::OBJECT_TYPES }
    let(:facet_count) { SearchResults::FacetCount.new(value: 'item', count: 10) }

    it 'renders a checkbox facet' do
      render_inline(component)

      expect(page).to have_css('section[aria-label="Object type"]')
      expect(page).to have_field('item', type: 'checkbox')
      expect(page).to have_no_button('Filter')
    end
  end

  context 'with a checkbox facet with excludes and an And/Or toggle' do
    let(:facet_config) { Search::Facets::COLLECTIONS }
    let(:facet_count) { SearchResults::FacetCount.new(value: 'druid:bc123df4567', label: 'Maps', count: 10) }

    it 'renders checkboxes, exclude links, and the toggle' do
      render_inline(component)

      expect(page).to have_field('Maps', type: 'checkbox')
      expect(page).to have_link('Exclude Maps', href: '/search?collection_druids_exclude%5B%5D=druid%3Abc123df4567')
      expect(page).to have_checked_field('Or')
    end
  end

  context 'with a dynamic facet with a date range' do
    let(:facet_config) { Search::Facets::REGISTERED_DATE }
    let(:facet_counts) { [facet_count] }
    let(:facet_count) { SearchResults::FacetCount.new(value: 'today', count: 5) }

    it 'renders a dynamic facet with date range inputs' do
      render_inline(component)

      expect(page).to have_link('Today')
      expect(page).to have_field('From (YYYY-MM-DD)', type: 'text')
    end
  end

  context 'with a dynamic facet without a date range' do
    let(:facet_config) { Search::Facets::IDENTIFIERS }
    let(:facet_counts) { [facet_count] }
    let(:facet_count) { SearchResults::FacetCount.new(value: 'has_doi', count: 5) }

    it 'renders a dynamic facet with exclude links and without date range inputs' do
      render_inline(component)

      expect(page).to have_link('Has DOI')
      expect(page).to have_link('Exclude Has DOI', href: '/search?identifiers_exclude%5B%5D=has_doi')
      expect(page).to have_no_field('From (YYYY-MM-DD)')
    end
  end

  context 'with a facet with a year range' do
    let(:facet_config) { Search::Facets::DATES }
    let(:facet_count) { SearchResults::FacetCount.new(value: '2001', count: 10) }

    it 'renders a basic facet with year range inputs and without facet search' do
      render_inline(component)

      expect(page).to have_link('2001')
      expect(page).to have_no_field('Search year')
      expect(page).to have_field('From', type: 'number')
      expect(page).to have_field('To', type: 'number')
    end
  end

  context 'with a hierarchical facet' do
    let(:facet_config) { Search::Facets::TAGS }
    let(:facet_counts) { instance_double(SearchResults::HierarchicalFacetCounts, page: 1, total_pages: 2, any?: true) }
    let(:facet_count) { SearchResults::HierarchicalFacetCount.new(value: '2|SMPL : Audio|-', count: 10) }

    it 'renders a hierarchical facet with paging and search' do
      render_inline(component)

      expect(page).to have_css('ul[data-controller="hierarchical-facet-value"] li', text: 'Audio')
      expect(page).to have_link('More Tags', href: '/search/tag_facets?facet_page=2')
      expect(page).to have_field('Search tag', type: 'text')
    end
  end

  context 'with a basic facet with excludes' do
    let(:facet_config) { Search::Facets::DATES }
    let(:facet_count) { SearchResults::FacetCount.new(value: '2001', count: 10) }

    it 'renders a facet with exclude links' do
      render_inline(component)

      expect(page).to have_link('2001', href: '/search?dates%5B%5D=2001')
      expect(page).to have_link(href: '/search?dates_exclude%5B%5D=2001')
    end
  end

  context 'with a basic facet with paging and search' do
    let(:facet_config) { Search::Facets::MIMETYPES }
    let(:facet_count) { SearchResults::FacetCount.new(value: 'application/pdf', count: 10) }

    it 'renders a facet with paging and search' do
      render_inline(component)

      expect(page).to have_link('application/pdf')
      expect(page).to have_link('More MIME types', href: '/search/mimetype_facets?facet_page=2')
      expect(page).to have_field('Search MIME type', type: 'text')
    end
  end
end
