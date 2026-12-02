# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Search::CurrentFilterComponent, type: :component do
  let(:component) { described_class.new(form_field:, values:, search_form:, facet_labels:) }
  let(:facet_labels) { {} }

  context 'with a keyword query' do
    let(:form_field) { 'query' }
    let(:values) { ['Miller OR octopus'] }
    let(:search_form) { ResultsSearchForm.new(query: 'Miller OR octopus') }

    it 'renders the query without a prefix' do
      render_inline(component)

      expect(page).to have_css('li', text: 'Miller OR octopus')
      expect(page).to have_no_css('.selected-item-separator')
      expect(page).to have_link('Remove Miller OR octopus', href: '/search')
    end

    context 'when the query is advanced' do
      let(:search_form) do
        ResultsSearchForm.new(advanced: true, query: 'Miller OR octopus', projects: ['Google Books'], page: 2)
      end

      it 'prefixes the expression and removes it while preserving other selections' do
        render_inline(component)

        expect(page).to have_css('li', text: /Advanced search\s+❯\s+Miller OR octopus/)
        expect(page).to have_link('Remove Advanced search > Miller OR octopus',
                                  href: '/advanced_search?advanced=true&projects%5B%5D=Google+Books')
      end
    end
  end

  context 'when there are current filters' do
    let(:form_field) { :projects }
    let(:values) { ['Project 1'] }
    let(:search_form) do
      ResultsSearchForm.new(
        object_types: %w[item collection],
        projects: ['Project 1', 'Project 2']
      )
    end

    it 'renders the current filter' do
      render_inline(component)

      expect(page).to have_css('li', text: /Project\s+❯\s+Project 1/)
      expect(page).to have_link('Remove Project > Project 1',
                                href: '/search?object_types%5B%5D=item&object_types%5B%5D=collection' \
                                      '&projects%5B%5D=Project+2')
    end
  end

  context 'when a filter has multiple values for a checkbox facet' do
    let(:form_field) { :object_types }
    let(:values) { %w[item collection] }
    let(:search_form) do
      ResultsSearchForm.new(
        object_types: %w[item collection],
        projects: ['Project 1']
      )
    end

    it 'renders the values in a single current filter' do
      render_inline(component)

      expect(page).to have_css('li', text: /Object type\s+❯\s+item OR collection/)
      expect(page).to have_link('Remove Object type > item OR collection', href: '/search?projects%5B%5D=Project+1')
    end
  end

  context 'when a filter has multiple values for a checkbox facet combined with And' do
    let(:form_field) { :languages }
    let(:values) { %w[English Spanish] }
    let(:search_form) { ResultsSearchForm.new(languages: %w[English Spanish], languages_operator: 'and') }

    it 'joins the values with AND and removes them all, keeping the operator' do
      render_inline(component)

      expect(page).to have_css('li', text: /Language\s+❯\s+English AND Spanish/)
      expect(page).to have_link('Remove Language > English AND Spanish', href: '/search?languages_operator=and')
    end
  end

  context 'when a filter for a dynamic facet' do
    let(:form_field) { :released_to_earthworks }
    let(:values) { ['year_to_date'] }
    let(:search_form) do
      ResultsSearchForm.new(
        released_to_earthworks: ['year_to_date']
      )
    end

    it 'renders the current filter' do
      render_inline(component)

      expect(page).to have_css('li', text: /Released to EarthWorks\s+❯\s+Year to date/)
    end
  end

  context 'when a filter for a missing value' do
    let(:form_field) { :languages }
    let(:values) { %w[English _missing_value] }
    let(:search_form) { ResultsSearchForm.new(languages: %w[English _missing_value]) }

    it 'renders the current filter with the No value label' do
      render_inline(component)

      expect(page).to have_css('li', text: /Language\s+❯\s+English OR No value/)
    end
  end

  context 'when a filter for a composite facet (e.g. Admin Policies)' do
    let(:form_field) { :admin_policy_druids }
    let(:values) { ['druid:bc123df4567'] }
    let(:search_form) { ResultsSearchForm.new(admin_policy_druids: values) }
    let(:facet_labels) { { 'druid:bc123df4567' => 'University Archives' } }

    it 'renders the resolved label instead of the raw druid' do
      render_inline(component)

      expect(page).to have_css('li', text: /APO\s+❯\s+University Archives/)
    end

    context 'when the druid has no resolved label' do
      let(:facet_labels) { {} }

      it 'falls back to the raw druid' do
        render_inline(component)

        expect(page).to have_css('li', text: /APO\s+❯\s+druid:bc123df4567/)
      end
    end
  end

  context 'when an excluded value for a composite facet (e.g. Collections)' do
    let(:form_field) { 'collection_druids_exclude' }
    let(:values) { ['druid:bc123df4567'] }
    let(:search_form) { ResultsSearchForm.new(collection_druids_exclude: values) }
    let(:facet_labels) { { 'druid:bc123df4567' => 'David Rumsey Map Collection' } }

    it 'renders the facet exclude label and the resolved label instead of the raw druid' do
      render_inline(component)

      expect(page).to have_css('li', text: /Collection exclude\s+❯\s+David Rumsey Map Collection/)
    end
  end

  context 'when a filter for a Multi-Item Deposit' do
    let(:form_field) { 'multi_item_deposit_action_ids' }
    let(:values) { [multi_item_deposit_action.id.to_s] }
    let(:search_form) { WorkflowGridSearchForm.new(multi_item_deposit_action_ids: values) }
    let(:multi_item_deposit_action) { create(:multi_item_deposit_action, description: 'Maps') }

    it 'renders the name of the Multi-Item Deposit without the field label' do
      render_inline(component)

      expect(page).to have_css('li', text: "Multi-item deposit #{multi_item_deposit_action.id}: Maps")
      expect(page).to have_no_css('li', text: '❯')
      expect(page).to have_link('', href: '/workflow_grid')
    end
  end

  context 'when a filter for a druid list' do
    let(:form_field) { 'druid_list_ids' }
    let(:values) { [druid_list.id.to_s] }
    let(:search_form) { ResultsSearchForm.new(druid_list_ids: values) }
    let(:druid_list) { create(:druid_list, druids: %w[druid:bc123df4567]) }

    it 'renders the name of the druid list without the field label' do
      render_inline(component)

      expect(page).to have_css('li', text: 'Druid list of 1 druid')
      expect(page).to have_no_css('li', text: '❯')
      expect(page).to have_link('', href: '/search')
    end
  end
end
