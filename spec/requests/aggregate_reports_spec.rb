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
      expect(page).to have_field('From druid list', type: 'radio', checked: true)
      expect(page).to have_field('All objects', type: 'radio', checked: false)
      expect(page.all('input[type="checkbox"]').map { |checkbox| checkbox.find(:xpath, '..').text.strip })
        .to eq(['APO', 'Collection', 'Status', 'Content type', 'Object type', 'MIME type', 'Rights', 'License',
                'Release', 'Totals'])
      expect(page).to have_button('Generate report')
      expect(page).to have_no_css('#report')
    end

    context 'with a last search' do
      before do
        cookies[:last_search] = signed_last_search_cookie(search_form: ResultsSearchForm.new(query: 'cats'),
                                                          total_results: 3)
        allow(Search::SolrService).to receive(:post)
          .and_return('response' => { 'docs' => [{ 'id' => 'druid:bc123df4567' }] })
      end

      it 'chooses the last search as the source' do
        get aggregate_report_path

        page = Capybara.string(response.body)
        expect(page).to have_field('From last search', type: 'radio', checked: true)
        expect(page).to have_css('p', text: '3 items for: "cats", including bc123df4567...')
      end
    end

    context 'with a report of a druid list', :solr do
      let(:druid_list) { create(:druid_list, druids: %w[druid:bc123df4567 druid:cd234fg5678]) }

      before do
        create(:solr_item, druid: 'druid:bc123df4567')
        create(:solr_item, druid: 'druid:cd234fg5678')
        create(:solr_item, druid: 'druid:df345gh6789')
      end

      it 'renders the report below the form, which keeps its choices' do
        get aggregate_report_path(aggregate_report: { source: 'druids', sections: %w[apo totals] },
                                  search: { druid_list_ids: [druid_list.id] })

        page = Capybara.string(response.body)
        expect(page).to have_field('From druid list', type: 'radio', checked: true)
        expect(page).to have_field('Enter druid list', with: "bc123df4567\ncd234fg5678")
        expect(page).to have_field('APO', checked: true)
        expect(page).to have_field('Collection', checked: false)
        expect(page).to have_css('#report h2', text: 'Report for 2 objects')
        expect(page).to have_css('#report p', text: 'Druid list of 2 druids')
        expect(page).to have_css('#report h3', count: 2)
      end
    end
  end

  describe 'create' do
    it 'stores a druid list and redirects to a report of it' do
      post aggregate_report_path, params: { aggregate_report: { source: 'druids', sections: %w[apo totals],
                                                                druid_list: "bc123df4567\tcd234fg5678" } }

      druid_list = DruidList.sole
      expect(druid_list.druids).to eq(%w[druid:bc123df4567 druid:cd234fg5678])
      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to(
        aggregate_report_path(aggregate_report: { source: 'druids', sections: %w[apo totals] },
                              search: { druid_list_ids: [druid_list.id.to_s] }, anchor: 'report')
      )
    end

    it 'redirects to a report of all objects' do
      post aggregate_report_path, params: { aggregate_report: { source: 'all', sections: %w[apo] } }

      expect(response).to redirect_to(aggregate_report_path(aggregate_report: { source: 'all', sections: %w[apo] },
                                                            anchor: 'report'))
    end

    context 'with a last search' do
      before do
        cookies[:last_search] = signed_last_search_cookie(search_form: ResultsSearchForm.new(query: 'cats', page: 2))
      end

      it 'redirects to a report of the last search' do
        post aggregate_report_path, params: { aggregate_report: { source: 'results', sections: %w[apo] } }

        expect(response).to redirect_to(
          aggregate_report_path(aggregate_report: { source: 'results', sections: %w[apo] }, search: { query: 'cats' },
                                anchor: 'report')
        )
      end
    end

    it 'shows an error for a druid list of more than 10,000 druids' do
      druid_list = Array.new(10_001) { |index| format('bc%<num1>03ddf%<num2>04d', num1: index % 1000, num2: index) }
                        .join(' ')
      post aggregate_report_path, params: { aggregate_report: { source: 'druids', druid_list:, sections: %w[apo] } }

      expect(response).to have_http_status(:unprocessable_content)
      page = Capybara.string(response.body)
      expect(page).to have_css('.invalid-feedback',
                               text: 'The list has 10,001 druids. Shorten it to 10,000 druids or fewer.')
      expect(DruidList.count).to eq(0)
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
