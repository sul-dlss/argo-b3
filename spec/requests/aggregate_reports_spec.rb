# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Aggregate reports' do
  let(:user) { create(:user, :reader) }

  before do
    sign_in(user)
  end

  describe 'show' do
    it 'renders the source and section choices, without a report' do
      get aggregate_report_path

      expect(response).to have_http_status(:ok)
      page = Capybara.string(response.body)
      expect(page).to have_css('h1', count: 1)
      expect(page).to have_css('h1', text: 'Aggregate report')
      expect(page).to have_title('Aggregate report | Argo B3', exact: true)
      expect(page).to have_css('fieldset legend', exact_text: 'Select source of items for report', normalize_ws: true)
      expect(page).to have_field('From last search', type: 'radio', disabled: true)
      expect(page).to have_field('All objects', type: 'radio', checked: true)
      expect(page).to have_no_field('From druid list')
      expect(page.all('input[type="checkbox"]').map { |checkbox| checkbox.find(:xpath, '..').text.strip })
        .to eq(['APO', 'Collection', 'Status', 'Content type', 'Object type', 'MIME type', 'Access Rights', 'License',
                'Release', 'Totals'])
      expect(page).to have_button('Generate report')
      expect(page).to have_no_css('#report')
    end

    context 'with a last search' do
      before do
        create(:last_search, user:, search_form_attributes: ResultsSearchForm.new(query: 'cats').attributes,
                             total_results: 3)
        allow(Search::SolrService).to receive(:post)
          .and_return('response' => { 'numFound' => 3, 'docs' => [{ 'id' => 'druid:bc123df4567' }] })
      end

      it 'chooses the last search as the source' do
        get aggregate_report_path

        page = Capybara.string(response.body)
        expect(page).to have_field('From last search', type: 'radio', checked: true)
        expect(page).to have_css('p', text: '3 items for: "cats", including bc123df4567...')
      end
    end

    context 'with a report of the last search', :solr do
      let(:search_form) { ResultsSearchForm.new(content_types: ['map']) }

      before do
        create(:last_search, user:, search_form_attributes: search_form.attributes, total_results: 2)
        create(:solr_item, druid: 'druid:bc123df4567', content_type: 'map')
        create(:solr_item, druid: 'druid:cd234fg5678', content_type: 'map')
        create(:solr_item, druid: 'druid:df345gh6789', content_type: 'book')
      end

      it 'renders the report below the form, which keeps its choices' do
        get aggregate_report_path(aggregate_report: { source: 'results', sections: %w[apo totals] },
                                  search: search_form.attributes)

        page = Capybara.string(response.body)
        expect(page).to have_field('From last search', type: 'radio', checked: true)
        expect(page).to have_field('APO', checked: true)
        expect(page).to have_field('Collection', checked: false)
        expect(page).to have_css('#report h2', text: 'Report for 2 objects')
        expect(page).to have_css('#report p', text: "Last search: #{search_form}")
        expect(page).to have_css('#report h3', count: 2)
        # Generating the report again from its page keeps its search.
        expect(page).to have_css('input[type="hidden"][name="search[content_types][]"][value="map"]', visible: :hidden)
      end
    end
  end

  describe 'the search that "From last search" runs on', :solr do
    before do
      create(:solr_item, druid: 'druid:bc123df4567', title: 'Map of the coast')
      create(:solr_item, druid: 'druid:fg456hj7890', title: 'Book of tides')
      # A later search in another tab, which the form does not use.
      create(:last_search, user:, search_form_attributes: ResultsSearchForm.new(query: 'tides').attributes)
    end

    it 'is a search given to the form, rather than the last search' do
      get aggregate_report_path, params: { search: { query: 'coast' } }

      page = Capybara.string(response.body)
      expect(page).to have_field('From last search', type: 'radio', checked: true)
      expect(page).to have_css('p', text: '1 items for: "coast", including bc123df4567')
      expect(page).to have_css('input[type="hidden"][name="search[query]"][value="coast"]', visible: :hidden)
    end

    it 'is the last search, carried by the form, without a search given' do
      get aggregate_report_path

      page = Capybara.string(response.body)
      expect(page).to have_css('p', text: '1 items for: "tides", including fg456hj7890')
      expect(page).to have_css('input[type="hidden"][name="search[query]"][value="tides"]', visible: :hidden)
    end

    it 'is the search the form showed when generating the report, even after a later search' do
      # The form showed the last search, "tides"; then the user searched for "coast" in another tab.
      user.last_search.update!(search_form_attributes: ResultsSearchForm.new(query: 'coast').attributes)
      post aggregate_report_path, params: { aggregate_report: { source: 'results', sections: %w[apo] },
                                            search: { query: 'tides' } }

      expect(response).to redirect_to(
        aggregate_report_path(aggregate_report: { source: 'results', sections: %w[apo] }, search: { query: 'tides' })
      )
    end

    it 'is not used for a report of all objects' do
      post aggregate_report_path, params: { aggregate_report: { source: 'all', sections: %w[apo] },
                                            search: { query: 'tides' } }

      expect(response).to redirect_to(aggregate_report_path(aggregate_report: { source: 'all', sections: %w[apo] }))
    end
  end

  describe 'create' do
    it 'redirects to a report of all objects' do
      post aggregate_report_path, params: { aggregate_report: { source: 'all', sections: %w[apo] } }

      expect(response).to redirect_to(aggregate_report_path(aggregate_report: { source: 'all', sections: %w[apo] }))
    end

    context 'with a last search' do
      before do
        create(:last_search, user:, search_form_attributes: ResultsSearchForm.new(query: 'cats', page: 2).attributes)
        allow(Search::SolrService).to receive(:post).and_return('response' => { 'numFound' => 1, 'docs' => [] })
      end

      # E.g., a form opened before the form carried its search.
      it 'redirects to a report of the last search when submitted without a search' do
        post aggregate_report_path, params: { aggregate_report: { source: 'results', sections: %w[apo] } }

        expect(response).to redirect_to(
          aggregate_report_path(aggregate_report: { source: 'results', sections: %w[apo] }, search: { query: 'cats' })
        )
      end
    end

    it 'shows an error without a section' do
      post aggregate_report_path, params: { aggregate_report: { source: 'all' } }

      expect(response).to have_http_status(:unprocessable_content)
      page = Capybara.string(response.body)
      expect(page).to have_css('.invalid-feedback', text: 'Select at least one section.')
    end
  end

  describe 'section', :solr do
    let(:user) { create(:user) }
    let(:readable_apo_druid) { 'druid:bc123df4567' }

    before do
      create(:permission, :read_restricted, workgroup: user.groups.first, target_druid: readable_apo_druid)
      create(:solr_item, apo_druid: readable_apo_druid, admin_policy_titles: ['Maps APO'], content_type: 'map')
      create(:solr_item, apo_druid: readable_apo_druid, admin_policy_titles: ['Maps APO'], content_type: 'book')
      create(:solr_item, apo_druid: 'druid:cd234fg5678', admin_policy_titles: ['Unreadable APO'], content_type: 'map')
    end

    it 'renders the section in its frame, counting only objects the user can read' do
      get section_aggregate_report_path('apo', search: { content_types: ['map'] })

      page = Capybara.string(response.body)
      expect(page).to have_css('turbo-frame#aggregate-report-apo')
      expect(page.all('tbody tr').map { |row| row.all('td').map(&:text) }).to eq([['Maps APO', '1']])
      expect(page).to have_link('Maps APO',
                                href: '/search?admin_policy_druids%5B%5D=druid%3Abc123df4567&content_types%5B%5D=map')
    end

    it 'renders the totals of only the objects the user can read' do
      # The items created above have no file counts, so they add nothing to the totals.
      solr = Search::SolrFactory.call
      solr.add(build(:solr_item, apo_druid: readable_apo_druid).merge(Search::Fields::FILE_COUNT => 3))
      solr.add(build(:solr_item, apo_druid: 'druid:cd234fg5678').merge(Search::Fields::FILE_COUNT => 10))
      solr.commit

      get section_aggregate_report_path('totals')

      page = Capybara.string(response.body)
      total_files_box = page.find('turbo-frame#aggregate-report-totals .show-box', text: 'Total files')
      expect(total_files_box.find('p').text.strip).to eq('3')
    end
  end
end
