# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Search facets', :solr do
  let(:no_match_messages) do
    {
      admin_policy_druids: 'No matching APOs', collection_druids: 'No matching collections',
      genres: 'No matching genres', languages: 'No matching languages', mimetypes: 'No matching MIME types',
      projects: 'No matching projects', regions: 'No matching regions', tags: 'No matching tags',
      tickets: 'No matching tickets', topics: 'No matching topics'
    }
  end

  before do
    create(:solr_item, :with_projects, :with_tags, :with_workflows,
           apo_druid: 'druid:bc123df4567', tickets: ['TESTREQ-1'])
    sign_in(create(:user, :reader))
  end

  Search::Facets::ROUTED.each do |facet_config|
    describe facet_config.facet_resource.to_s do
      # Facet ids derive from the config's form field, e.g. wps_workflows -> wps-workflows-facet.
      let(:page_frame) { "turbo-frame id=\"#{facet_config.form_field.to_s.dasherize}-facet-page1\"" }

      it 'returns the first page of facet values in each search view' do
        get "/search/#{facet_config.facet_resource}", params: { query: 'test', facet_page: 1 }
        expect(response.body).to include(page_frame)

        get "/workflow_grid/#{facet_config.facet_resource}", params: { query: 'test', facet_page: 1 }
        expect(response.body).to include(page_frame)
      end

      if facet_config.facet_search
        it 'returns search results' do
          get "/search/#{facet_config.facet_resource}/search", params: { query: 'test', q: 'a' }

          expect(response).to have_http_status(:ok)
        end

        it 'says when nothing matches' do
          get "/search/#{facet_config.facet_resource}/search", params: { query: 'test', q: 'zzzz no match' }

          expect(Nokogiri::HTML.fragment(response.body).css('li').map(&:text))
            .to eq([no_match_messages.fetch(facet_config.form_field)])
        end
      end
    end
  end

  describe 'a simple facet' do
    it 'returns facet values and search results' do
      get search_genre_facets_path, params: { query: 'test', facet_page: 1 }
      expect(response.body).to include('Maps')

      get search_search_genre_facets_path, params: { query: 'test', q: 'maps' }
      expect(response.body).to include('data-autocomplete-value="Maps"')
    end
  end

  describe 'facet search suggestions' do
    before do
      create(:solr_item, genres: ['Books'])
      create(:solr_item, genres: %w[Books Maps])
    end

    # Maps: 2 items; Books: 2 items; 1 item has only Maps, 1 has only Books.
    def suggestion_counts
      Nokogiri::HTML.fragment(response.body).css('li').to_h do |li|
        [li['data-autocomplete-value'], li.at_css('.facet-count').text.to_i]
      end
    end

    it 'counts suggestions under Or without narrowing by the checked values' do
      get search_search_genre_facets_path, params: { query: 'test', q: 's', genres: ['Maps'] }

      expect(suggestion_counts).to eq('Books' => 2, 'Maps' => 2)
    end

    it 'narrows suggestions under And by the checked values' do
      get search_search_genre_facets_path, params: { query: 'test', q: 's', genres: ['Maps'], genres_operator: 'and' }

      expect(suggestion_counts).to eq('Books' => 1, 'Maps' => 2)
    end

    it 'suggests excluded values under Or and And' do
      get search_search_genre_facets_path, params: { query: 'test', q: 's', genres_exclude: ['Maps'] }
      expect(suggestion_counts).to eq('Books' => 2, 'Maps' => 2)

      get search_search_genre_facets_path, params: { query: 'test', q: 's', genres_exclude: ['Maps'],
                                                     genres_operator: 'and' }
      expect(suggestion_counts).to eq('Books' => 2, 'Maps' => 2)
    end
  end

  describe 'more facet search matches than are shown' do
    def suggestion_items
      Nokogiri::HTML.fragment(response.body).css('li')
    end

    it 'shows 25 suggestions, then says matches are cut off only when there are more than 25' do
      create(:solr_item, genres: (1..25).map { |number| format('Genre %02d', number) })
      get search_search_genre_facets_path, params: { query: 'test', q: 'Genre' }
      expect(suggestion_items.size).to eq(25)
      expect(response.body).not_to include('Showing the first')

      create(:solr_item, genres: ['Genre 26'])
      get search_search_genre_facets_path, params: { query: 'test', q: 'Genre' }
      expect(suggestion_items.size).to eq(26)
      expect(suggestion_items.css('[role="option"]').size).to eq(25)
      expect(suggestion_items.last.text).to eq('Showing the first 25 matches.')
    end
  end

  describe 'a composite facet' do
    it 'displays the label and filters and searches on the druid' do
      get search_admin_policy_facets_path, params: { query: 'test', facet_page: 1 }
      expect(response.body).to include('University Archives')

      get search_search_admin_policy_facets_path, params: { query: 'test', q: 'Archives' }
      expect(response.body).to include('data-autocomplete-value="druid:bc123df4567"')
    end
  end

  describe 'a lazy facet' do
    it 'returns the facet frame without a page param' do
      get search_ticket_facets_path, params: { query: 'test' }

      expect(response.body).to include('turbo-frame id="tickets-facet"')
      expect(response.body).to include('TESTREQ-1')
    end

    it 'returns only the page with a page param' do
      get search_ticket_facets_path, params: { query: 'test', facet_page: 1 }

      expect(response.body).not_to include('turbo-frame id="tickets-facet"')
      expect(response.body).to include('turbo-frame id="tickets-facet-page1"')
    end
  end

  describe 'a hierarchical facet' do
    it 'returns the facet frame with top-level values' do
      get search_tag_facets_path, params: { query: 'test' }

      expect(response.body).to include('turbo-frame id="tags-facet"')
      expect(response.body).to include('Tag 1')
    end

    it 'returns child facet values' do
      get children_search_tag_facets_path, params: { query: 'test', parent_value: 'Tag 2' }

      expect(response.body).to include('turbo-frame id="children-of-tag-2"')
      expect(response.body).to include('Tag 2a')
    end

    it 'returns hierarchical search results' do
      get search_search_tag_facets_path, params: { query: 'test', q: '2a' }

      expect(response.body).to include('data-autocomplete-value="Tag 2 : Tag 2a"')
    end
  end

  describe 'the workflows facet' do
    it 'returns workflows and their processes' do
      get search_workflow_facets_path, params: { query: 'test' }
      expect(response.body).to include('turbo-frame id="wps-workflows-facet"')
      expect(response.body).to include('accessionWF')

      get children_search_workflow_facets_path, params: { query: 'test', parent_value: 'accessionWF' }
      expect(response.body).to include('turbo-frame id="children-of-accessionwf"')
      expect(response.body).to include('shelve')
    end
  end
end
