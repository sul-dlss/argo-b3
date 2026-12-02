# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Search::ItemQueryBuilder do
  subject(:item_query) { described_class.call(search_form:, user_scope:) }

  let(:user) { create(:user, :admin) }
  let(:user_scope) { Permissions::UserScope.new(groups: user.groups) }

  context 'with a blank search form' do
    let(:search_form) { ResultsSearchForm.new(query: '') }

    it 'builds the correct query parts' do
      result = described_class.call(search_form:, user_scope:)
      expect(result).to include('q.alt': '*:*', defType: 'dismax', TZ: 'America/Los_Angeles')
      expect(result).not_to have_key(:fq)
      expect(result).to have_key(:qf)
    end
  end

  context 'with a query' do
    let(:search_form) { ResultsSearchForm.new(query: 'test') }

    it 'builds the correct query parts' do
      result = described_class.call(search_form:, user_scope:)
      expect(result).to include(q: 'test')
    end
  end

  context 'when debug is true' do
    let(:search_form) { ResultsSearchForm.new(debug: true) }

    it 'includes debugQuery in the result' do
      result = described_class.call(search_form:, user_scope:)
      expect(result).to include(debugQuery: true)
    end
  end

  context 'with Multi-Item Deposits' do
    let(:search_form) { WorkflowGridSearchForm.new(multi_item_deposit_action_ids: [multi_item_deposit_action.id.to_s]) }
    let(:multi_item_deposit_action) { create(:multi_item_deposit_action) }

    before do
      create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:bc123df4567')
      create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:cd234fg5678')
      create(:item_deposit_action, druid: 'druid:df345gh6789')
    end

    it 'filters by the druids of the Multi-Item Deposits' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq]).first).to start_with('{!terms f=id}')
      expect(Array(result[:fq]).first.delete_prefix('{!terms f=id}').split(','))
        .to contain_exactly('druid:bc123df4567', 'druid:cd234fg5678')
    end

    context 'when the Multi-Item Deposits have no Item Deposits' do
      let(:search_form) { WorkflowGridSearchForm.new(multi_item_deposit_action_ids: ['0']) }

      it 'filters out all objects' do
        result = described_class.call(search_form:, user_scope:)
        expect(Array(result[:fq])).to include('-id:[* TO *]')
      end
    end
  end

  context 'with druid lists' do
    let(:search_form) { ResultsSearchForm.new(druid_list_ids: [druid_list.id.to_s, other_druid_list.id.to_s]) }
    let(:druid_list) { create(:druid_list, druids: %w[druid:bc123df4567 druid:cd234fg5678]) }
    let(:other_druid_list) { create(:druid_list, druids: %w[druid:cd234fg5678 druid:df345gh6789]) }

    it 'filters by the druids of the lists' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq]).first).to start_with('{!terms f=id}')
      expect(Array(result[:fq]).first.delete_prefix('{!terms f=id}').split(','))
        .to contain_exactly('druid:bc123df4567', 'druid:cd234fg5678', 'druid:df345gh6789')
    end

    context 'when the lists do not exist' do
      let(:search_form) { ResultsSearchForm.new(druid_list_ids: ['0']) }

      it 'filters out all objects' do
        result = described_class.call(search_form:, user_scope:)
        expect(Array(result[:fq])).to include('-id:[* TO *]')
      end
    end
  end

  context 'with object types (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(object_types: %w[dro collection]) }

    it 'builds the correct filter query for object types' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq]))
        .to include("{!tag=#{Search::Fields::OBJECT_TYPES}}#{Search::Fields::OBJECT_TYPES}:(\"dro\" OR \"collection\")")
    end
  end

  context 'with access rights (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(access_rights: ['dark']) }

    it 'builds the correct filter query for access rights' do
      result = described_class.call(search_form:, user_scope:)
      field = Search::Fields::ACCESS_RIGHTS
      expect(Array(result[:fq])).to include("{!tag=#{field}}#{field}:(\"dark\")")
    end
  end

  context 'with multiple genres (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(genres: %w[maps poetry]) }

    it 'ORs the values and tags the filter query' do
      result = described_class.call(search_form:, user_scope:)
      field = Search::Fields::GENRES
      expect(Array(result[:fq])).to include("{!tag=#{field}}#{field}:(\"maps\" OR \"poetry\")")
    end
  end

  context 'with multiple genres combined with And (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(genres: %w[maps poetry], genres_operator: 'and') }

    it 'ANDs the values in the filter query' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq])).to include("#{Search::Fields::GENRES}:(\"maps\" AND \"poetry\")")
    end
  end

  context 'with a missing value for genres (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(genres: ['_missing_value']) }

    it 'filters on objects without a genre' do
      result = described_class.call(search_form:, user_scope:)
      field = Search::Fields::GENRES
      expect(Array(result[:fq])).to include("{!tag=#{field}}(*:* -#{field}:[* TO *])")
    end
  end

  context 'with a genre and a missing value for genres combined with And (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(genres: %w[maps _missing_value], genres_operator: 'and') }

    it 'ANDs the genre and missing value in the filter query' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq]))
        .to include("(#{Search::Fields::GENRES}:(\"maps\") AND (*:* -#{Search::Fields::GENRES}:[* TO *]))")
    end
  end

  context 'with selected and excluded languages (facet filter query)' do
    let(:search_form) do
      ResultsSearchForm.new(languages: %w[English _missing_value], languages_exclude: %w[French German])
    end

    it 'ORs the values and tags both filter queries' do
      result = described_class.call(search_form:, user_scope:)
      field = Search::Fields::LANGUAGES
      expect(Array(result[:fq]))
        .to include("{!tag=#{field}}(#{field}:(\"English\") OR (*:* -#{field}:[* TO *]))",
                    "{!tag=#{field}}-#{field}:(\"French\" OR \"German\")")
    end
  end

  context 'with selected and excluded languages combined with And (facet filter query)' do
    let(:search_form) do
      ResultsSearchForm.new(languages: %w[English _missing_value], languages_exclude: %w[French German],
                            languages_operator: 'and')
    end

    it 'ANDs the selected values without tagging them and ORs the excluded values' do
      result = described_class.call(search_form:, user_scope:)
      field = Search::Fields::LANGUAGES
      expect(Array(result[:fq]))
        .to include("(#{field}:(\"English\") AND (*:* -#{field}:[* TO *]))",
                    "{!tag=#{field}}-#{field}:(\"French\" OR \"German\")")
    end
  end

  context 'with multiple languages combined with And (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(languages: %w[English Spanish], languages_operator: 'and') }

    it 'ANDs the values' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq])).to include("#{Search::Fields::LANGUAGES}:(\"English\" AND \"Spanish\")")
    end
  end

  context 'with admin policy druids (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(admin_policy_druids: ['druid:bc123df4567']) }

    it 'builds the correct filter query for admin policy druids' do
      result = described_class.call(search_form:, user_scope:)
      field = Search::Fields::APO_DRUID
      expect(Array(result[:fq])).to include("{!tag=#{field}}#{field}:(\"druid\\:bc123df4567\")")
    end
  end

  context 'with collection druids (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(collection_druids: ['druid:bc123df4567']) }

    it 'builds the correct filter query for collection druids' do
      result = described_class.call(search_form:, user_scope:)
      field = Search::Fields::COLLECTION_DRUIDS
      expect(Array(result[:fq])).to include("{!tag=#{field}}#{field}:(\"druid\\:bc123df4567\")")
    end
  end

  context 'with agreement druids (filter query)' do
    let(:search_form) { ResultsSearchForm.new(agreement_druids: ['druid:bc123df4567']) }

    it 'builds the correct filter query for agreement druids' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq])).to include('agreement_ssi:("druid\\:bc123df4567")')
    end
  end

  context 'with licenses (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(licenses: ['https://creativecommons.org/publicdomain/zero/1.0/legalcode']) }

    it 'builds the correct filter query for license URIs' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq])).to include(
        "{!tag=#{Search::Fields::LICENSE_URI}}#{Search::Fields::LICENSE_URI}:(\"https\\:\\/\\/creativecommons.org\\/publicdomain\\/zero\\/1.0\\/legalcode\")"
      )
    end
  end

  context 'with last updated by (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(last_updated_by: ['jlittman']) }

    it 'builds the correct filter query for the user' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq])).to include("#{Search::Fields::LAST_UPDATED_BY}:(\"jlittman\")")
    end
  end

  context 'with a facet value containing a double quote (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(projects: ['2" quad']) }

    it 'escapes the double quote so the filter query is valid Solr syntax' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq])).to include("#{Search::Fields::PROJECTS_EXPLODED}:(\"2\\\" quad\")")
    end
  end

  context 'with access rights exclude (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(access_rights_exclude: ['dark']) }

    it 'builds the correct filter query for access rights exclude' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq])).to include("{!tag=#{Search::Fields::ACCESS_RIGHTS}}-#{Search::Fields::ACCESS_RIGHTS}:(\"dark\")")
    end
  end

  context 'with multiple access rights exclude (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(access_rights_exclude: %w[dark world]) }

    it 'ORs the values in the tagged filter query' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq]))
        .to include("{!tag=#{Search::Fields::ACCESS_RIGHTS}}-#{Search::Fields::ACCESS_RIGHTS}:(\"dark\" OR \"world\")")
    end
  end

  context 'with released to earthworks (dynamic facet)' do
    let(:search_form) { ResultsSearchForm.new(released_to_earthworks: %w[year_to_date never]) }

    it 'builds the correct filter query for released to earthworks' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq]))
        .to include('(released_to_earthworks_dtpsidv:[NOW/YEAR TO *]) AND (-released_to_earthworks_dtpsidv:[* TO *])')
    end

    context 'with an unknown value' do
      let(:search_form) { ResultsSearchForm.new(released_to_earthworks: %w[last_week never]) }

      it 'ignores the unknown value' do
        result = described_class.call(search_form:, user_scope:)
        expect(Array(result[:fq])).to include('(-released_to_earthworks_dtpsidv:[* TO *])')
      end
    end
  end

  context 'with embargo release date (dynamic facet)' do
    let(:search_form) { ResultsSearchForm.new(embargo_release_date: %w[next_7_days]) }

    it 'builds a filter query for upcoming embargo release dates' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq]))
        .to include('(embargo_release_dtpsimdv:[NOW/DAY TO NOW/DAY+7DAYS})')
    end
  end

  context 'with earliest accessioned date (dynamic facet)' do
    context 'with from and to dates' do
      let(:search_form) do
        ResultsSearchForm.new(earliest_accessioned_date_from: '2023-01-01', earliest_accessioned_date_to: '2023-12-31')
      end

      it 'builds a filter query for whole Pacific days, both included' do
        result = described_class.call(search_form:, user_scope:)
        expect(Array(result[:fq]))
          .to include("#{Search::Fields::EARLIEST_ACCESSIONED_DATE}:[2023-01-01T08:00:00Z TO 2024-01-01T08:00:00Z}")
      end
    end

    context 'with from date' do
      let(:search_form) { ResultsSearchForm.new(earliest_accessioned_date_from: '2023-01-01') }

      it 'builds the correct filter query for earliest accessioned date' do
        result = described_class.call(search_form:, user_scope:)
        expect(Array(result[:fq]))
          .to include("#{Search::Fields::EARLIEST_ACCESSIONED_DATE}:[2023-01-01T08:00:00Z TO *]")
      end
    end

    context 'with to date' do
      let(:search_form) { ResultsSearchForm.new(earliest_accessioned_date_to: '2023-12-31') }

      it 'builds the correct filter query for earliest accessioned date' do
        result = described_class.call(search_form:, user_scope:)
        expect(Array(result[:fq]))
          .to include("#{Search::Fields::EARLIEST_ACCESSIONED_DATE}:[* TO 2024-01-01T08:00:00Z}")
      end
    end
  end

  context 'with a date range during daylight saving time (dynamic facet)' do
    let(:search_form) { ResultsSearchForm.new(registered_date_from: '2026-07-01', registered_date_to: '2026-07-01') }

    it 'builds a filter query for the Pacific day' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq]))
        .to include("#{Search::Fields::REGISTERED_DATE}:[2026-07-01T07:00:00Z TO 2026-07-02T07:00:00Z}")
    end
  end

  context 'with a year range (facet filter query)' do
    let(:search_form) { ResultsSearchForm.new(dates_from: '-10', dates_to: '2020') }

    it 'builds a range filter query on the integer publication year' do
      result = described_class.call(search_form:, user_scope:)
      expect(Array(result[:fq])).to include('publication_year_ipsidv:[-10 TO 2020]')
    end

    context 'with only a from year' do
      let(:search_form) { ResultsSearchForm.new(dates_from: '2000') }

      it 'builds an open-ended range filter query' do
        result = described_class.call(search_form:, user_scope:)
        expect(Array(result[:fq])).to include('publication_year_ipsidv:[2000 TO *]')
      end
    end

    context 'with only a to year' do
      let(:search_form) { ResultsSearchForm.new(dates_to: '2020') }

      it 'builds an open-ended range filter query' do
        result = described_class.call(search_form:, user_scope:)
        expect(Array(result[:fq])).to include('publication_year_ipsidv:[* TO 2020]')
      end
    end

    context 'with a year range and a selected year' do
      let(:search_form) { ResultsSearchForm.new(dates: ['2001'], dates_from: '2000', dates_to: '2020') }

      it 'builds both filter queries' do
        result = described_class.call(search_form:, user_scope:)
        expect(Array(result[:fq]))
          .to include('publication_year_ssidv:("2001")', 'publication_year_ipsidv:[2000 TO 2020]')
      end
    end
  end
end
