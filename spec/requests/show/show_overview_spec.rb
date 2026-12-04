# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Show overview' do
  let(:druid) { 'druid:bc123cd4567' }
  let(:token) do
    Rails.application.message_verifier(:argo).generate(druid, purpose: 'show', expires_at: 1.week.from_now.end_of_day)
  end
  let(:cocina_object) { build(:dro_with_metadata, id: druid) }
  let(:solr_doc) do
    {
      Search::Fields::ID => druid,
      Search::Fields::OBJECT_TYPES => [object_type],
      Search::Fields::CONTENT_TYPES => ['image'],
      Search::Fields::APO_DRUID => ['druid:mx456pq7890'],
      Search::Fields::APO_TITLE => ['My APO'],
      Search::Fields::SOURCE_ID => 'sul:source-123',
      Search::Fields::CONSTITUENT_OF_TITLE_DRUIDS => constituent_of
    }
  end

  let(:user) { create(:user) }
  let(:object_type) { 'item' }
  let(:constituent_of) { [] }
  let(:version_service) do
    version_service_double(druid:, open?: false, closeable?: false, closed?: true, openable?: true)
  end

  before do
    sign_in(user)
    allow(Sdr::Repository).to receive_messages(find: cocina_object, find_solr: solr_doc)
    allow(Sdr::VersionService).to receive(:new).with(druid:).and_return(version_service)
    allow(Sdr::WorkflowService).to receive(:process_errors_for).with(druid:).and_return([])
  end

  describe 'GET /objects/:druid/overview' do
    context 'when the object is a constituent of a virtual object' do
      let(:constituent_of) { ['Map set:druid:bb777bb7777'] }

      it 'links to the virtual object' do
        get "/objects/#{token}/overview"

        rendered_page = Capybara.string(response.body)
        table = rendered_page.find('table#virtual-objects-table')
        expect(table).to have_css('caption h2', text: 'Virtual objects')
        expect(table).to have_css('tbody tr', count: 1)
        expect(table).to have_link('Map set', href: '/objects/druid:bb777bb7777')
      end
    end

    context 'when the object is a constituent of several virtual objects' do
      let(:constituent_of) { ['Map set:druid:bb777bb7777', 'Atlas: volumes:druid:dd666dd6666'] }

      it 'lists one row per virtual object' do
        get "/objects/#{token}/overview"

        rows = Capybara.string(response.body).all('table#virtual-objects-table tbody tr')
        expect(rows.map { |row| row.text.strip }).to eq(['Map set', 'Atlas: volumes'])
        expect(rows.last).to have_link('Atlas: volumes', href: '/objects/druid:dd666dd6666')
      end
    end

    context 'when the object is not a constituent of a virtual object' do
      let(:constituent_of) { [] }

      it 'does not render the virtual objects section' do
        get "/objects/#{token}/overview"

        rendered_page = Capybara.string(response.body)
        expect(rendered_page).to have_table('identification-table')
        expect(rendered_page).to have_no_table('virtual-objects-table')
        expect(rendered_page).to have_no_text('Virtual objects')
      end
    end

    context 'when the object is an item' do
      it 'renders the Identifiers section without a Druid row, and the Use and reproduction and Copyright cards' do
        get "/objects/#{token}/overview"

        rendered_page = Capybara.string(response.body)
        expect(rendered_page.find('table#overview-table tr', text: 'Druid')).to have_text('bc123cd4567')
        expect(rendered_page).to have_css('h2', text: 'Identifiers')
        table = rendered_page.find('table#identification-table[aria-label="Identifiers"]')
        expect(table).to have_no_css('caption')
        expect(table).to have_no_css('th', text: 'Druid')
        expect(table.find('tr', text: 'Source ID')).to have_text('sul:source-123')
        expect(table).to have_no_text('Edit source ID')
        expect(rendered_page).to have_css('h2', text: 'Use and reproduction')
        expect(rendered_page).to have_css('h2', text: 'Copyright')
      end
    end

    context 'when the user can edit the virtual object' do
      let(:object_type) { 'virtual object' }

      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      end

      it 'renders enabled pencils to the edit item form, and no Druid row in Identifiers' do
        get "/objects/#{token}/overview"

        rendered_page = Capybara.string(response.body)
        expect(rendered_page).to have_link('Edit APO, collections, rights', href: "/items/#{druid}/edit?tab=rights")
        expect(rendered_page).to have_link('Edit description', href: "/items/#{druid}/edit?tab=description")
        expect(rendered_page.find('table#identification-table')).to have_no_css('th', text: 'Druid')
      end
    end

    context 'when the user can edit the item' do
      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      end

      it 'renders enabled pencils to the edit item form' do
        get "/objects/#{token}/overview"

        rendered_page = Capybara.string(response.body)
        expect(rendered_page).to have_css('table#apo-collection-rights-table[aria-label="APO, collection, rights"]')
        expect(rendered_page).to have_link('Edit APO, collections, rights', href: "/items/#{druid}/edit?tab=rights")
        expect(rendered_page).to have_link('Edit description', href: "/items/#{druid}/edit?tab=description")
      end

      it 'renders an enabled content type pencil that opens managing files on item details' do
        get "/objects/#{token}/overview"

        row = Capybara.string(response.body).find('table#overview-table tr', text: 'Content type')
        expect(row).to have_text('Image')
        expect(row).to have_link('Edit content type', href: "/contents/#{druid}/edit?open_on=first")
      end
    end

    context 'when the user can edit the item but its version is not editable' do
      let(:version_service) { version_service_double(druid:, editable?: false) }

      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      end

      it 'renders a disabled content type pencil' do
        get "/objects/#{token}/overview"

        row = Capybara.string(response.body).find('table#overview-table tr', text: 'Content type')
        expect(row).to have_css('a.disabled[aria-disabled="true"][tabindex="-1"]', text: 'Edit content type')
        expect(row).to have_no_link('Edit content type')
      end

      it 'renders disabled edit item pencils' do
        get "/objects/#{token}/overview"

        rendered_page = Capybara.string(response.body)
        expect(rendered_page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit APO, collections, rights')
        expect(rendered_page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit description')
        expect(rendered_page).to have_no_link('Edit APO, collections, rights')
        expect(rendered_page).to have_no_link('Edit description')
      end
    end

    context 'when the user cannot edit the item' do
      it 'renders a disabled content type pencil' do
        get "/objects/#{token}/overview"

        row = Capybara.string(response.body).find('table#overview-table tr', text: 'Content type')
        expect(row).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit content type')
      end

      it 'renders disabled edit item pencils' do
        get "/objects/#{token}/overview"

        rendered_page = Capybara.string(response.body)
        expect(rendered_page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit APO, collections, rights')
        expect(rendered_page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit description')
      end
    end

    context 'when the object is an agreement' do
      let(:object_type) { 'agreement' }
      let(:cocina_object) { build(:agreement_with_metadata, id: druid) }

      before do
        allow(Search::SolrService).to receive(:post).and_return({ 'response' => { 'numFound' => 0 } })
      end

      it 'does not render a content type pencil' do
        get "/objects/#{token}/overview"

        row = Capybara.string(response.body).find('table#overview-table tr', text: 'Content type')
        expect(row).to have_no_text('Edit content type')
      end

      it 'renders the Identifiers section without a Druid row, and no Use and reproduction or Copyright cards' do
        get "/objects/#{token}/overview"

        rendered_page = Capybara.string(response.body)
        table = rendered_page.find('table#identification-table')
        expect(table).to have_css('caption h2', text: 'Identifiers')
        expect(table.all('th').map { |header| header.text.strip })
          .to eq(['Source ID', 'Folio Instance HRID', 'Barcode', 'DOI'])
        expect(rendered_page).to have_no_text('Use and reproduction')
        expect(rendered_page).to have_no_text('Copyright')
      end

      it 'renders the APO, collection, rights caption without edit item pencils' do
        get "/objects/#{token}/overview"

        rendered_page = Capybara.string(response.body)
        expect(rendered_page.find('table#apo-collection-rights-table'))
          .to have_css('caption h2', text: 'APO, collection, rights')
        expect(rendered_page).to have_no_text('Edit APO, collections, rights')
        expect(rendered_page).to have_no_text('Edit description')
      end

      context 'when the user can edit the agreement' do
        before do
          create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
        end

        it 'renders an enabled Source ID pencil that links to the Edit agreement form' do
          get "/objects/#{token}/overview"

          row = Capybara.string(response.body).find('table#identification-table tr', text: 'Source ID')
          expect(row).to have_text('sul:source-123')
          expect(row).to have_link('Edit source ID', href: "/agreements/#{druid}/edit")
        end
      end

      context 'when the user can edit the agreement but its version is not editable' do
        let(:version_service) { version_service_double(druid:, editable?: false) }

        before do
          create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
        end

        it 'renders a disabled Source ID pencil' do
          get "/objects/#{token}/overview"

          row = Capybara.string(response.body).find('table#identification-table tr', text: 'Source ID')
          expect(row).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit source ID')
          expect(row).to have_no_link('Edit source ID')
        end
      end

      context 'when the user cannot edit the agreement' do
        it 'renders a disabled Source ID pencil' do
          get "/objects/#{token}/overview"

          row = Capybara.string(response.body).find('table#identification-table tr', text: 'Source ID')
          expect(row).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit source ID')
          expect(row).to have_no_link('Edit source ID')
        end
      end
    end

    context 'when the object is a collection' do
      let(:object_type) { 'collection' }
      let(:cocina_object) { build(:collection_with_metadata, id: druid) }
      let(:catalog_record_id) { ['a6525053'] }
      let(:solr_doc) do
        {
          Search::Fields::ID => druid,
          Search::Fields::OBJECT_TYPES => ['collection'],
          Search::Fields::APO_DRUID => ['druid:mx456pq7890'],
          Search::Fields::APO_TITLE => ['My APO'],
          Search::Fields::SOURCE_ID => source_id,
          Search::Fields::CATALOG_RECORD_ID => catalog_record_id
        }
      end
      let(:source_id) { 'sulcollection:1234' }

      before do
        allow(Searchers::CollectionItemCount).to receive(:call).and_return(3)
      end

      it 'renders the Identifiers table between APO and rights and Permissions, without the HRID in Overview' do
        get "/objects/#{token}/overview"

        rendered_page = Capybara.string(response.body)
        expect(rendered_page.all('h2').map { |heading| heading.text.strip })
          .to eq(['Overview', 'APO and rights', 'Identifiers', 'Permissions'])
        table = rendered_page.find('table#identifiers-table')
        expect(table.all('th').map { |header| header.text.strip }).to eq(['Source ID', 'FOLIO Instance HRID'])
        expect(table.find('tr', text: 'Source ID')).to have_text('sulcollection:1234')
        expect(table.find('tr', text: 'FOLIO Instance HRID').find('td').text.squish).to eq('a6525053 Edit description')
        expect(rendered_page.find('table#overview-table')).to have_no_text('HRID')
      end

      context 'without a source ID or FOLIO Instance HRID' do
        let(:source_id) { nil }
        let(:catalog_record_id) { nil }

        it 'renders a blank FOLIO Instance HRID row with its pencil, and no Source ID row' do
          get "/objects/#{token}/overview"

          table = Capybara.string(response.body).find('table#identifiers-table')
          expect(table.all('th').map { |header| header.text.strip }).to eq(['FOLIO Instance HRID'])
          expect(table.find('td').text.strip).to eq('Edit description')
        end
      end

      context 'when the user can edit the collection' do
        before do
          create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
        end

        it 'renders enabled pencils to the edit collection form, and no Edit permissions pencil' do
          get "/objects/#{token}/overview"

          rendered_page = Capybara.string(response.body)
          expect(rendered_page).to have_link('Edit APO and rights', href: "/collections/#{druid}/edit?tab=rights")
          expect(rendered_page.find('table#identifiers-table tr', text: 'FOLIO Instance HRID'))
            .to have_link('Edit description', href: "/collections/#{druid}/edit?tab=description")
          expect(rendered_page).to have_no_text('Edit permissions')
        end
      end

      context 'when the user can edit the collection but its version is not editable' do
        let(:version_service) { version_service_double(druid:, editable?: false) }

        before do
          create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
        end

        it 'renders disabled pencils' do
          get "/objects/#{token}/overview"

          rendered_page = Capybara.string(response.body)
          expect(rendered_page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit APO and rights')
          expect(rendered_page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit description')
          expect(rendered_page).to have_no_link('Edit APO and rights')
          expect(rendered_page).to have_no_link('Edit description')
        end
      end

      context 'when the user cannot edit the collection' do
        it 'renders disabled pencils' do
          get "/objects/#{token}/overview"

          rendered_page = Capybara.string(response.body)
          expect(rendered_page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit APO and rights')
          expect(rendered_page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit description')
        end
      end

      context 'when the user is an admin' do
        let(:user) { create(:user, :admin) }

        it 'renders the Edit permissions pencil' do
          get "/objects/#{token}/overview"

          expect(Capybara.string(response.body))
            .to have_link('Edit permissions', href: "/admin/objects/#{druid}/permissions")
        end
      end
    end
  end
end
