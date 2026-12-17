# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Items' do
  let(:user) { create(:user, :reader) }

  describe 'new' do
    before do
      create(:permission, :edit, workgroup: user.groups.first, target_druid: 'druid:hv992ry2431')
      allow(Searchers::AdminPolicyList).to receive(:call).and_return([['My APO', 'druid:hv992ry2431']])
      sign_in(user)
    end

    it 'offers only the APOs the user can edit' do
      get '/items/new'

      expect(response).to have_http_status(:ok)
      expect(Searchers::AdminPolicyList).to have_received(:call).with(user_scope: Permissions::UserScope,
                                                                      editable: true)
    end

    it 'names the register buttons in double quotes in the help text' do
      get '/items/new'

      expect(Capybara.string(response.body)).to have_text(
        'Choose "Register and add files" to proceed with your deposit. If you\'re not ready to deposit your item, ' \
        'choose "Register only" to return to it later.'
      )
    end

    it 'cancels to the referring page' do
      get '/items/new', headers: { 'HTTP_REFERER' => 'http://www.example.com/search?q=maps' }

      expect(Capybara.string(response.body)).to have_link('Cancel', href: 'http://www.example.com/search?q=maps')
    end

    it 'cancels to the dashboard when coming from another register form' do
      get '/items/new', headers: { 'HTTP_REFERER' => 'http://www.example.com/collections/new' }

      expect(Capybara.string(response.body)).to have_link('Cancel', href: '/')
    end
  end

  describe 'new with the registration settings of an item' do
    let(:cocina_object) do
      build(:dro_with_metadata, id: 'druid:bc123df4567', type: Cocina::Models::ObjectType.map,
                                admin_policy_id: 'druid:hv992ry2431', collection_ids: ['druid:xz987wv6543'],
                                source_id: 'sul:abc123', title: 'Source item title')
        .new(access: { view: 'stanford', download: 'none', copyright: 'Copyright © Stanford University.' })
    end
    let(:release_tags) do
      [Dor::Services::Client::ReleaseTag.new(to: 'Searchworks', release: true, what: 'self', who: 'jdoe',
                                             date: '2026-01-01T00:00:00Z')]
    end

    before do
      allow(Sdr::Repository).to receive_messages(find: cocina_object, release_tags:)
      allow(Sdr::AdministrativeTags).to receive(:list).and_return(['Project : Maps'])
      allow(Searchers::AdminPolicyList).to receive(:call).and_return([['My APO', 'druid:hv992ry2431']])
      allow(Searchers::TitlesByDruid).to receive(:call).and_return('druid:xz987wv6543' => 'My Collection')
      sign_in(user)
    end

    context 'when the user can register with the item’s APO and collections' do
      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: 'druid:hv992ry2431')
        create(:permission, :edit, workgroup: user.groups.first, target_druid: 'druid:xz987wv6543')
      end

      it 'prefills the settings without the identifiers or description and keeps them from the APO defaults' do
        get '/items/new', params: { from_druid: 'druid:bc123df4567' }

        expect(response).to have_http_status(:ok)
        page = Capybara.string(response.body)
        expect(page).to have_select('item[content_type]', selected: 'map')
        expect(page).to have_select('item[apo_druid]', visible: :all, selected: 'My APO')
        expect(page).to have_select('item[collection_druids][]', visible: :all, selected: ['My Collection'])
        expect(page).to have_select('item[access_view]', selected: 'Stanford')
        expect(page).to have_select('item[access_download]', selected: 'None')
        expect(page).to have_field('item[copyright]', with: 'Copyright © Stanford University.')
        expect(page).to have_field('item[project_tags_attributes][0][tag]', with: 'Maps')
        expect(page).to have_select('item[release_tags_attributes][searchworks_target]', selected: 'Release')
        expect(page).to have_select('item[release_tags_attributes][earthworks_target]',
                                    selected: 'Follow collection settings')
        expect(page).to have_css('input[name="item[source_id]"]:not([value])')
        expect(page).to have_css('input[name="item[title]"]:not([value])')
        expect(page).to have_css('[data-controller="apo-defaults"][data-apo-defaults-apply-on-connect-value="false"]')
        expect(Sdr::Repository).to have_received(:find).with(druid: 'druid:bc123df4567')
      end
    end

    context 'when the user cannot register with the item’s APO' do
      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: 'druid:xz987wv6543')
      end

      it 'denies access' do
        get '/items/new', params: { from_druid: 'druid:bc123df4567' }

        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'create' do
    context 'when invalid' do
      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: 'druid:bc123df4567')
        create(:permission, :edit, workgroup: user.groups.first, target_druid: 'druid:xz987wv6543')
        allow(Searchers::AdminPolicyList).to receive(:call).and_return([['My APO', 'druid:hv992ry2431']])
        allow(Searchers::TitlesByDruid).to receive(:call)
          .and_return('druid:bc123df4567' => 'Art History Slides', 'druid:xz987wv6543' => 'xz987wv6543')
        sign_in(user)
      end

      it 'renders the selected collections, labeled with their titles' do
        # No title is provided, so the item is invalid.
        post '/items', params: { item: { collection_druids: ['', 'druid:bc123df4567', 'druid:xz987wv6543'] } }

        expect(response).to have_http_status(:unprocessable_content)
        page = Capybara.string(response.body)
        expect(page).to have_select('Collections', visible: :all, selected: ['Art History Slides', 'xz987wv6543'])
        expect(Searchers::TitlesByDruid).to have_received(:call)
          .with(druids: %w[druid:bc123df4567 druid:xz987wv6543])
      end

      it 'requires a web archive seed to be in a collection' do
        post '/items', params: { item: { title: 'https://example.com',
                                         content_type: Cocina::Models::ObjectType.webarchive_seed,
                                         collection_druids: [''] } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(Capybara.string(response.body))
          .to have_invalid_feedback('Collections', 'A web archive seed must be in a collection.')
      end

      it 'cancels to the dashboard' do
        post '/items', params: { item: { title: '' } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(Capybara.string(response.body)).to have_link('Cancel', href: '/')
      end
    end

    context 'when the form params are missing' do
      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: 'druid:bc123df4567')
        allow(Sdr::Repository).to receive(:register)
        sign_in(user)
      end

      it 'responds with a bad request' do
        post '/items'

        expect(response).to have_http_status(:bad_request)
        expect(Sdr::Repository).not_to have_received(:register)
      end
    end

    context 'when the user cannot edit the APO' do
      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: 'druid:bc123df4567')
        allow(Sdr::Repository).to receive(:register)
        sign_in(user)
      end

      it 'denies access' do
        post '/items', params: { item: { apo_druid: 'druid:hv992ry2431', title: 'My item' } }

        expect(response).to redirect_to(root_path)
        expect(flash[:danger]).to eq 'You are not authorized to perform the requested action.'
        expect(Sdr::Repository).not_to have_received(:register)
      end
    end
  end

  describe 'edit' do
    let(:druid) { 'druid:bc123df4567' }
    let(:cocina_object) { build(:dro_with_metadata, id: druid, type: Cocina::Models::ObjectType.book) }
    let(:version_service) do
      version_service_double(open?: open, editable?: true, version_description: 'Fixing the title')
    end

    before do
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      allow(Sdr::Repository).to receive(:find).and_return(cocina_object)
      allow(Sdr::VersionService).to receive(:new).and_return(version_service)
      allow(Sdr::PurgeService).to receive(:purgeable?).and_return(true)
      allow(Searchers::AdminPolicyList).to receive(:call).and_return([])
      allow(Searchers::TitlesByDruid).to receive(:call) do |druids:|
        druids.index_with { |druid| DruidSupport.bare_druid_from(druid) }
      end
      sign_in(user)
    end

    context 'when the version is open' do
      let(:open) { true }

      it 'opens on the Description tab, with Source ID first' do
        get "/items/#{druid}/edit"

        page = Capybara.string(response.body)
        expect(page.all('[role="tab"]').map { |tab| tab.text.squish.delete_suffix(' * (contains required fields)') })
          .to eq(['Description', 'APO, collection, rights', 'Deposit'])
        expect(page).to have_css('[role="tab"][aria-selected="true"]', text: 'Description')
        expect(page.find_by_id('description-pane').first('input:not([type="hidden"])')[:name]).to eq('item[source_id]')
      end

      it 'offers the description field editor, prefilled with the description, or a spreadsheet upload' do
        get "/items/#{druid}/edit"

        page = Capybara.string(response.body)
        expect(page).to have_checked_field('Edit fields')
        expect(page).to have_unchecked_field('Upload spreadsheet')
        expect(page).to have_css('input[name^="item[description_fields][title]"][name$="[value]"]' \
                                 '[value="factory DRO title"]')
        expect(page).to have_field('item[description_csv_file]')
      end

      context 'with the tab param of the removed Item details tab' do
        it 'opens on the Description tab' do
          get "/items/#{druid}/edit?tab=details"

          expect(Capybara.string(response.body)).to have_css('[role="tab"][aria-selected="true"]', text: 'Description')
        end
      end

      context 'with a tab param that is not a string' do
        it 'opens on the Description tab' do
          get "/items/#{druid}/edit?tab[]=rights"

          expect(Capybara.string(response.body)).to have_css('[role="tab"][aria-selected="true"]', text: 'Description')
        end
      end

      context 'with a tab param' do
        it 'opens on that tab' do
          get "/items/#{druid}/edit?tab=rights"

          page = Capybara.string(response.body)
          expect(page).to have_css('[role="tab"][aria-selected="true"]', text: 'APO, collection, rights')
          expect(page).to have_css('[role="tab"][aria-selected="false"]', text: 'Description')
        end
      end

      it 'renders the purge button for a first version' do
        get "/items/#{druid}/edit"

        page = Capybara.string(response.body)
        expect(page).to have_link('Purge', href: "/objects/#{druid}/purge", count: 3)
        expect(page).to have_no_link('Discard draft')
        expect(Sdr::PurgeService).to have_received(:purgeable?).with(druid:, version: 1).once
      end

      context 'when the open version is not the first version' do
        let(:cocina_object) { build(:dro_with_metadata, id: druid, version: 2) }
        let(:version_service) do
          version_service_double(open?: true, editable?: true, version: 2, discardable?: true)
        end

        # A later version is not purgeable without checking SDR.
        before { allow(Sdr::PurgeService).to receive(:purgeable?).and_call_original }

        it 'renders the discard draft button' do
          get "/items/#{druid}/edit"

          page = Capybara.string(response.body)
          expect(page).to have_link('Discard draft', href: "/objects/#{druid}/discard_draft", count: 3)
          expect(page.find('main')).to have_no_link('Purge')
        end
      end

      it 'prefills the version description from the open version' do
        get "/items/#{druid}/edit"

        expect(response).to have_http_status(:ok)
        expect(Capybara.string(response.body)).to have_field('Version description', with: 'Fixing the title')
        expect(Sdr::VersionService).to have_received(:new).with(druid:).once
      end

      it 'renders the save as draft and deposit buttons' do
        get "/items/#{druid}/edit"

        expect(Capybara.string(response.body)).to have_button('Save as draft', count: 3)
        expect(Capybara.string(response.body)).to have_button('Deposit', type: 'submit', count: 1)
      end

      it 'renders the lock as a hidden field' do
        get "/items/#{druid}/edit"

        expect(Capybara.string(response.body)).to have_field('item[lock]', type: :hidden, with: cocina_object.lock)
      end

      it 'renders a link to download the description spreadsheet' do
        get "/items/#{druid}/edit"

        link = Capybara.string(response.body).find_link('Download description spreadsheet')
        druid_token = link[:href][%r{/objects/([^/]+)/descriptive_csv}, 1]
        expect(Rails.application.message_verifier(:argo).verify(druid_token, purpose: 'show')).to eq(druid)
      end

      it 'renders the refresh checkbox with an explanation' do
        get "/items/#{druid}/edit"

        page = Capybara.string(response.body)
        expect(page).to have_field('Refresh on deposit', type: 'checkbox', checked: false)
        expect(page).to have_css('.alert-info', text: 'If checked, this item will be refreshed every time')
      end
    end

    context 'when the item has a Folio catalog link' do
      let(:open) { true }
      let(:cocina_object) do
        build(:dro_with_metadata, id: druid, type: Cocina::Models::ObjectType.book).then do |dro|
          dro.new(identification: dro.identification.to_h.merge(
            catalogLinks: [{ catalog: 'folio', catalogRecordId: 'in11403803', refresh: true,
                             partLabel: 'v. 1', sortKey: '1' },
                           { catalog: 'folio', catalogRecordId: 'in222', refresh: false }],
            barcode: '36105010362304'
          ))
        end
      end

      it 'prefills the catalog record ids, refresh setting, barcode, and serials' do
        get "/items/#{druid}/edit"

        page = Capybara.string(response.body)
        expect(page).to have_field('FOLIO Instance HRID', with: 'in11403803')
        expect(page).to have_field('Refresh on deposit', type: 'checkbox', checked: true)
        expect(page).to have_field('item[additional_folio_catalog_links_attributes][0][catalog_record_id]',
                                   with: 'in222')
        expect(page).to have_button('Add another FOLIO Instance HRID')
        expect(page).to have_field('Barcode', with: '36105010362304')
        expect(page).to have_field('Part label', with: 'v. 1')
        expect(page).to have_field('Sort key', with: '1')
      end
    end

    context 'when rendering the rights' do
      let(:open) { true }
      let(:cocina_object) do
        build(:dro_with_metadata, id: druid, type: Cocina::Models::ObjectType.book)
          .then { |dro| dro.new(access: dro.access.to_h.merge(license: Constants::LICENSE_OPTIONS.first[:uri])) }
      end

      it 'renders the rights fields with the current values' do
        get "/items/#{druid}/edit"

        page = Capybara.string(response.body)
        expect(page).to have_select('License', selected: Constants::LICENSE_OPTIONS.first[:label])
        expect(page).to have_field('Copyright')
        expect(page).to have_field('Use and reproduction')
        expect(page).to have_field('Without embargo', type: 'radio', checked: true)
      end

      it 'renders the button that applies the APO defaults, without applying them when the form is shown' do
        get "/items/#{druid}/edit"

        page = Capybara.string(response.body)
        expect(page).to have_css('[data-controller="apo-defaults"][data-apo-defaults-apply-on-connect-value="false"]')
        expect(page).to have_button('Apply APO defaults')
      end

      context 'when the item is embargoed' do
        let(:release_date) { (DateTime.now + 1.year).strftime('%Y-03-15') }
        let(:cocina_object) do
          build(:dro_with_metadata, id: druid, type: Cocina::Models::ObjectType.book)
            .new(access: { view: 'stanford', download: 'stanford',
                           embargo: { releaseDate: "#{release_date}T00:00:00Z", view: 'world', download: 'world' } })
        end

        it 'renders the embargo release date' do
          get "/items/#{druid}/edit"

          page = Capybara.string(response.body)
          expect(page).to have_field('With embargo', type: 'radio', checked: true)
          expect(page).to have_field('When will this embargo end?', type: 'text', with: release_date)
        end
      end

      context 'when the user can select the current APO' do
        before do
          allow(Searchers::AdminPolicyList).to receive(:call)
            .and_return([['My APO', cocina_object.administrative.hasAdminPolicy]])
        end

        it 'selects the APO by title from the APOs the user can edit' do
          get "/items/#{druid}/edit"

          expect(Capybara.string(response.body)).to have_select('APO', selected: 'My APO', options: ['My APO'])
          expect(Searchers::AdminPolicyList).to have_received(:call).with(user_scope: Permissions::UserScope,
                                                                          editable: true)
        end
      end

      context 'when the user cannot otherwise select the current APO' do
        let(:apo_druid) { cocina_object.administrative.hasAdminPolicy }

        before do
          allow(Searchers::TitlesByDruid).to receive(:call).and_return(apo_druid => 'Restricted APO')
        end

        it 'adds the APO as an option labeled with its title' do
          get "/items/#{druid}/edit"

          expect(Capybara.string(response.body)).to have_select('APO', selected: 'Restricted APO')
          expect(Searchers::TitlesByDruid).to have_received(:call).with(druids: ['druid:hv992ry2431'])
        end
      end

      context 'when the current APO is not found' do
        it 'adds the APO as an option labeled with its druid' do
          get "/items/#{druid}/edit"

          expect(Capybara.string(response.body)).to have_select('APO', selected: 'hv992ry2431')
        end
      end
    end

    context 'when the version is closed' do
      let(:open) { false }

      it 'renders an empty version description' do
        get "/items/#{druid}/edit"

        expect(response).to have_http_status(:ok)
        expect(Capybara.string(response.body).find_field('Version description').value).to be_blank
      end
    end

    context 'when depositing stopped with a process in error' do
      let(:version_service) do
        version_service_double(editable?: false, assembly_stopped_with_error?: true,
                               version_description: 'Fixing the title')
      end

      it 'renders the save as draft buttons without a deposit button' do
        get "/items/#{druid}/edit"

        expect(response).to have_http_status(:ok)
        page = Capybara.string(response.body)
        expect(page).to have_button('Save as draft', count: 3)
        expect(page).to have_no_button('Deposit', type: 'submit')
      end
    end
  end

  describe 'update' do
    let(:druid) { 'druid:bc123df4567' }
    let(:cocina_object) { build(:dro_with_metadata, id: druid, type: Cocina::Models::ObjectType.book) }
    let(:opened_cocina_object) { cocina_object.new(version: 2, lock: 'opened-lock') }
    let(:version_service) do
      version_service_double(open?: open, editable?: editable, version_description: 'Changed type')
    end
    let(:open) { true }
    let(:editable) { true }
    let(:item_params) do
      { content_type: Cocina::Models::ObjectType.image, version_description: 'Changed type', lock: cocina_object.lock }
    end
    let(:commit) { ItemsController::DRAFT_VALUE }

    before do
      create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      allow(Sdr::Repository).to receive(:find).and_return(cocina_object)
      allow(Sdr::Repository).to receive(:update) { |cocina_object:, **| cocina_object }
      allow(Sdr::VersionService).to receive_messages(new: version_service, open: opened_cocina_object)
      allow(Sdr::Repository).to receive(:accession)
      allow(Sdr::PurgeService).to receive(:purgeable?).and_return(true)
      sign_in(user)
    end

    context 'when the form params are missing' do
      it 'responds with a bad request' do
        patch "/items/#{druid}", params: { commit: }

        expect(response).to have_http_status(:bad_request)
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when the version is open' do
      it 'saves without opening a new version' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(flash[:toast]).to eq('Item updated.')
        expect(Sdr::VersionService).to have_received(:new).with(druid:).once
        expect(Sdr::VersionService).not_to have_received(:open)
        expect(Sdr::Repository).to have_received(:update)
          .with(cocina_object: having_attributes(type: Cocina::Models::ObjectType.image, lock: cocina_object.lock),
                user_name: user.sunetid, description: nil)
        expect(Sdr::Repository).not_to have_received(:accession)
        expect(version_service).not_to have_received(:update_description)
        expect(TrackedDeposit.count).to eq(0)
      end
    end

    context 'when adding a collection the user cannot edit' do
      let(:item_params) do
        { version_description: 'Changed collection', lock: cocina_object.lock,
          collection_druids: ['druid:cd234fg5678'] }
      end

      before do
        allow(Sdr::Repository).to receive(:find_solr).with(druid: 'druid:cd234fg5678')
                                                     .and_return({ Search::Fields::ID => 'druid:cd234fg5678' })
      end

      it 'denies access' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(root_path)
        expect(flash[:danger]).to eq 'You are not authorized to perform the requested action.'
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when keeping a collection the user cannot edit' do
      let(:cocina_object) do
        build(:dro_with_metadata, id: druid).new(structural: { isMemberOf: ['druid:cd234fg5678'] })
      end
      let(:item_params) do
        { version_description: 'Changed type', lock: cocina_object.lock,
          content_type: Cocina::Models::ObjectType.image, collection_druids: ['druid:cd234fg5678'] }
      end

      it 'saves' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::Repository).to have_received(:update)
          .with(cocina_object: having_attributes(type: Cocina::Models::ObjectType.image), user_name: user.sunetid,
                description: nil)
      end
    end

    context 'when changing to an APO the user cannot edit' do
      let(:item_params) do
        { version_description: 'Changed APO', lock: cocina_object.lock, apo_druid: 'druid:cd234fg5678' }
      end

      it 'denies access' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(root_path)
        expect(flash[:danger]).to eq 'You are not authorized to perform the requested action.'
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when changing to an APO the user can edit' do
      let(:new_apo_druid) { 'druid:cd234fg5678' }
      let(:item_params) { { version_description: 'Changed APO', lock: cocina_object.lock, apo_druid: new_apo_druid } }

      before { create(:permission, :edit, workgroup: user.groups.first, target_druid: new_apo_druid) }

      it 'saves' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::Repository).to have_received(:update)
          .with(cocina_object: having_attributes(administrative: having_attributes(hasAdminPolicy: new_apo_druid)),
                user_name: user.sunetid, description: nil)
      end
    end

    context 'when saving as a draft and editing files' do
      let(:commit) { ItemsController::DRAFT_TO_ADD_FILES_VALUE }

      it 'saves and redirects to the content edit page, opening on the first step' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to("/contents/#{druid}/edit?open_on=first")
        expect(flash[:toast]).to eq('Item updated.')
        expect(Sdr::Repository).to have_received(:update)
        expect(Sdr::Repository).not_to have_received(:accession)
      end
    end

    context 'when a catalog record id is provided' do
      let(:item_params) do
        { version_description: 'Changed type', lock: cocina_object.lock, catalog_record_id: 'in11403803',
          catalog_link_refresh: '1', barcode: '36105010362304', catalog_link_part_label: 'v. 1',
          catalog_link_sort_key: '1' }
      end

      before { allow(CatalogRepository).to receive(:exists?).and_return(true) }

      it 'saves the Folio catalog link with the serials and the barcode' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::Repository).to have_received(:update) do |cocina_object:, **|
          expect(cocina_object.identification.barcode).to eq('36105010362304')
          expect(cocina_object.identification.catalogLinks.map(&:to_h))
            .to eq([{ catalog: 'folio', catalogRecordId: 'in11403803', refresh: true, partLabel: 'v. 1',
                      sortKey: '1' }])
        end
      end
    end

    context 'when saving as a draft with an open version and a changed version description' do
      let(:item_params) { { version_description: 'Changed type and title', lock: cocina_object.lock } }

      it 'updates the version description' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(version_service).to have_received(:update_description)
          .with(description: 'Changed type and title', user_name: user.sunetid)
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when depositing with an open version and a changed version description' do
      let(:commit) { ItemsController::DEPOSIT_VALUE }
      let(:item_params) { { version_description: 'Changed type and title', lock: cocina_object.lock } }

      it 'updates the version description before accessioning' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(version_service).to have_received(:update_description)
          .with(description: 'Changed type and title', user_name: user.sunetid).ordered
        expect(Sdr::Repository).to have_received(:accession).ordered
      end
    end

    context 'when the rights changed' do
      let(:item_params) do
        { license: Constants::LICENSE_OPTIONS.first[:uri], copyright: 'Copyright © Stanford University.',
          with_embargo: 'false', limit_collection_by_apo: '1', collection_druids: [''],
          version_description: 'Changed type', lock: cocina_object.lock }
      end

      it 'saves the rights' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::Repository).to have_received(:update)
          .with(cocina_object: having_attributes(access: having_attributes(
            license: Constants::LICENSE_OPTIONS.first[:uri], copyright: 'Copyright © Stanford University.'
          )), user_name: user.sunetid, description: nil)
      end
    end

    context 'when a description spreadsheet is provided' do
      let(:item_params) do
        { description_csv_file: fixture_file_upload('item_description.csv', 'text/csv'),
          version_description: 'Changed type', lock: cocina_object.lock }
      end

      it 'saves the description from the spreadsheet' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::Repository).to have_received(:update)
          .with(cocina_object: having_attributes(description: having_attributes(
            title: [having_attributes(value: 'A spreadsheet title')]
          )), user_name: user.sunetid, description: nil)
      end
    end

    context 'when additional catalog record ids are provided' do
      let(:item_params) do
        { version_description: 'Changed type', lock: cocina_object.lock, catalog_record_id: 'in11403803',
          additional_folio_catalog_links_attributes: { '0' => { catalog_record_id: 'in222' },
                                                       '3' => { catalog_record_id: 'in333' } } }
      end

      before { allow(CatalogRepository).to receive(:exists?).and_return(true) }

      it 'saves the Folio catalog links' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::Repository).to have_received(:update) do |cocina_object:, **|
          expect(cocina_object.identification.catalogLinks.map(&:catalogRecordId)).to eq(%w[in11403803 in222 in333])
        end
      end

      context 'when an additional catalog record id is not found in FOLIO' do
        before do
          allow(CatalogRepository).to receive(:exists?)
            .with(catalog_record_id: 'in333', allow_catalog_errors: true).and_return(false)
        end

        it 'renders the errors without saving' do
          patch "/items/#{druid}", params: { item: item_params, commit: }

          expect(response).to have_http_status(:unprocessable_content)
          expect(response.body).to include('was not found in FOLIO')
          expect(Sdr::Repository).not_to have_received(:update)
        end
      end
    end

    context 'when an invalid description spreadsheet is provided' do
      let(:item_params) do
        { description_csv_file: fixture_file_upload('item_description_invalid.csv', 'text/csv'),
          version_description: 'Changed type', lock: cocina_object.lock }
      end

      it 'renders the errors without saving' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('Title column not found.')
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when description fields are provided' do
      let(:item_params) do
        { description_source: 'fields',
          description_fields: { title: [{ value: 'An edited title', type: '' }],
                                note: [{ value: 'An abstract.', type: 'abstract' }] },
          version_description: 'Changed type', lock: cocina_object.lock }
      end

      it 'saves the description from the fields, keeping the fields the editor does not show' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::Repository).to have_received(:update)
          .with(cocina_object: having_attributes(description: having_attributes(
            title: [having_attributes(value: 'An edited title')],
            note: [having_attributes(value: 'An abstract.', type: 'abstract')],
            purl: 'https://purl.stanford.edu/bc123df4567'
          )), user_name: user.sunetid, description: nil)
      end
    end

    context 'when the description fields mix entry shapes and have fields the editor does not show' do
      let(:item_params) do
        { description_source: 'fields',
          description_fields: {
            title: {
              '111111111111' => { _original: { structuredValue: [{ value: 'Birds', type: 'main title' }] }.to_json,
                                  type: '', struct_parts: [{ value: 'Birds', type: 'main title' }] },
              '222222222222' => { _original: { value: 'Birds of America', type: 'alternative' }.to_json,
                                  value: 'Birds of America', type: 'alternative' }
            },
            subject: {
              '333333333333' => { _original: { value: 'Birds', type: 'topic', source: { code: 'lcsh' } }.to_json,
                                  value: 'Birds', type: 'topic', source_code: 'lcsh' },
              '444444444444' => { _struct_original: { source: { code: 'lcsh' } }.to_json,
                                  struct_parts: [{ value: 'Birds', type: 'topic' }, { value: 'Ohio', type: 'place' }] }
            },
            language: {
              '555555555555' => { _original: { code: 'eng', value: 'English', source: { code: 'iso639-2b' } }.to_json,
                                  code: 'eng', value: 'English (edited)' }
            },
            form: {
              '666666666666' => { _original: { value: 'still image', type: 'resource type',
                                               source: { value: 'MODS resource types' } }.to_json,
                                  value: 'still image', type: 'resource type', source_code: '' }
            }
          },
          version_description: 'Changed type', lock: cocina_object.lock }
      end

      it 'saves every entry, keeping the fields the editor does not show' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(Sdr::Repository).to have_received(:update) do |cocina_object:, **|
          description = cocina_object.description.to_h
          expect(description[:title].pluck(:value, :type))
            .to eq([[nil, nil], ['Birds of America', 'alternative']])
          expect(description[:subject].pluck(:value)).to eq(['Birds', nil])
          expect(description[:subject].last[:structuredValue].pluck(:value)).to eq(%w[Birds Ohio])
          expect(description[:language]).to match([hash_including(code: 'eng', value: 'English (edited)',
                                                                  source: hash_including(code: 'iso639-2b'))])
          expect(description[:form].first[:source]).to include(value: 'MODS resource types')
        end
      end
    end

    context 'when the description fields are unchanged' do
      let(:item_params) do
        { description_source: 'fields', description_fields: { title: [{ value: 'factory DRO title', type: '' }] },
          version_description: 'Changed type', lock: cocina_object.lock }
      end

      it 'does not save' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when a description field edited as JSON is not valid JSON' do
      let(:item_params) do
        { description_source: 'fields', description_fields: { title: [{ _raw_json: '{"value": ' }] },
          version_description: 'Changed type', lock: cocina_object.lock }
      end

      it 'renders the error without saving' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('The description is not valid')
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when every title is removed in the description fields' do
      let(:item_params) do
        { description_source: 'fields', description_fields: { note: [{ value: 'An abstract.', type: 'abstract' }] },
          version_description: 'Changed type', lock: cocina_object.lock }
      end

      it 'renders the error without saving' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('Add at least one title.')
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when only the attributes that control the form are submitted' do
      let(:item_params) do
        { with_embargo: 'false', limit_collection_by_apo: '1', collection_druids: [''],
          version_description: 'Changed type', lock: cocina_object.lock }
      end

      it 'does not save' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when depositing with an open version' do
      let(:commit) { ItemsController::DEPOSIT_VALUE }

      it 'saves and then starts accessioning the saved object' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(flash[:toast]).to eq('Item updated and deposit started.')
        expect(Sdr::VersionService).not_to have_received(:open)
        expect(Sdr::Repository).to have_received(:update).ordered
        expect(Sdr::Repository).to have_received(:accession)
          .with(cocina_object: having_attributes(type: Cocina::Models::ObjectType.image), user_name: user.sunetid,
                context: {})
          .ordered
      end

      it 'tracks the deposit for the depositing user' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(TrackedDeposit.sole).to have_attributes(druid:, version: 1, user:)
      end

      it 'tracks the additional recipients chosen for the deposit' do
        recipient = create(:user)
        patch "/items/#{druid}", params: { item: item_params.merge(recipient_ids: ['', recipient.id.to_s]), commit: }

        expect(TrackedDeposit.sole.recipients).to contain_exactly(recipient)
      end
    end

    context 'when depositing a later version with a new user version' do
      let(:version_service) do
        version_service_double(open?: true, editable?: true, version: 2, version_description: 'Changed type')
      end
      let(:commit) { ItemsController::DEPOSIT_VALUE }

      it 'starts accessioning with a new user version' do
        patch "/items/#{druid}", params: { item: item_params.merge(new_user_version: true, access_view: 'world',
                                                                   access_download: 'world'), commit: }

        expect(Sdr::Repository).to have_received(:accession).with(hash_including(context: { userVersions: 'new' }))
      end
    end

    context 'when depositing a later version with a new user version and the feature is off' do
      let(:version_service) do
        version_service_double(open?: true, editable?: true, version: 2, version_description: 'Changed type')
      end
      let(:commit) { ItemsController::DEPOSIT_VALUE }

      before { allow(Settings.feature_flags).to receive(:new_user_version).and_return(false) }

      it 'starts accessioning without a new user version' do
        patch "/items/#{druid}", params: { item: item_params.merge(new_user_version: true, access_view: 'world',
                                                                   access_download: 'world'), commit: }

        expect(Sdr::Repository).to have_received(:accession).with(hash_including(context: {}))
      end
    end

    context 'when depositing a later version as dark with a new user version' do
      let(:version_service) do
        version_service_double(open?: true, editable?: true, version: 2, version_description: 'Changed type')
      end
      let(:commit) { ItemsController::DEPOSIT_VALUE }

      it 'starts accessioning without a new user version' do
        patch "/items/#{druid}", params: { item: item_params.merge(new_user_version: true, access_view: 'dark',
                                                                   access_download: 'none'), commit: }

        expect(Sdr::Repository).to have_received(:accession).with(hash_including(context: {}))
      end
    end

    context 'when depositing a structure that is invalid for the content type' do
      let(:cocina_object) do
        build(:dro_with_metadata, id: druid, type: Cocina::Models::ObjectType.book)
          .new(access: { view: 'world', download: 'world' })
      end
      let(:item_params) { { version_description: 'Redeposit', lock: cocina_object.lock } }
      let(:commit) { ItemsController::DEPOSIT_VALUE }

      before do
        content = create(:content, druid:, lock: cocina_object.lock)
        # Published files in a file resource are an error for a book.
        create(:content_file, content_file_set: create(:content_file_set, content:, file_set_type: 'file'),
                              publish: true)
        allow(Searchers::AdminPolicyList).to receive(:call).and_return([])
        allow(Searchers::TitlesByDruid).to receive(:call) do |druids:|
          druids.index_with { |druid| DruidSupport.bare_druid_from(druid) }
        end
      end

      it 'renders the edit page with the error without depositing' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to have_http_status(:unprocessable_content)
        expect(Capybara.string(response.body)).to have_css('.invalid-feedback', text: 'The files are not valid ' \
                                                                                      'for the content type.')
        expect(Sdr::Repository).not_to have_received(:accession)
      end
    end

    context 'when the mutable content has unsaved changes' do
      let(:item_params) { { version_description: 'Redeposit', lock: cocina_object.lock } }

      before do
        content = create(:content, :mutable, druid:, lock: cocina_object.lock)
        # A file that has not been staged is an unsaved change.
        create(:content_file_binary, content:, file_location: 'attached')
        allow(Searchers::AdminPolicyList).to receive(:call).and_return([])
        allow(Searchers::TitlesByDruid).to receive(:call) do |druids:|
          druids.index_with { |druid| DruidSupport.bare_druid_from(druid) }
        end
      end

      context 'when depositing' do
        let(:commit) { ItemsController::DEPOSIT_VALUE }

        it 'renders the edit page with the error without depositing' do
          patch "/items/#{druid}", params: { item: item_params, commit: }

          expect(response).to have_http_status(:unprocessable_content)
          expect(Capybara.string(response.body))
            .to have_css('.invalid-feedback', text: 'Files have unsaved changes. Save or deposit them ' \
                                                    'from "Add files and deposit".')
          expect(Sdr::Repository).not_to have_received(:accession)
        end
      end

      context 'when saving as a draft' do
        it 'is not blocked by the unsaved changes' do
          patch "/items/#{druid}", params: { item: item_params, commit: }

          expect(response).to redirect_to(object_path(druid))
        end
      end
    end

    context 'when depositing with a closed version and nothing changed' do
      let(:open) { false }
      let(:commit) { ItemsController::DEPOSIT_VALUE }
      let(:item_params) { { version_description: 'Redeposit', lock: cocina_object.lock } }

      it 'opens a new version and starts accessioning it without saving' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::VersionService).to have_received(:open)
          .with(druid:, description: 'Redeposit', opening_user_name: user.sunetid)
        expect(Sdr::Repository).not_to have_received(:update)
        expect(Sdr::Repository).to have_received(:accession)
          .with(cocina_object: opened_cocina_object, user_name: user.sunetid, context: {})
      end

      it 'tracks the deposit of the opened version' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(TrackedDeposit.sole).to have_attributes(druid:, version: 2, user:)
      end
    end

    context 'when the version is closed and there is a version description' do
      let(:open) { false }

      it 'opens a new version and saves against it' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::VersionService).to have_received(:open)
          .with(druid:, description: 'Changed type', opening_user_name: user.sunetid)
        expect(version_service).not_to have_received(:update_description)
        expect(Sdr::Repository).to have_received(:update)
          .with(cocina_object: having_attributes(type: Cocina::Models::ObjectType.image, version: 2,
                                                 lock: 'opened-lock'),
                user_name: user.sunetid, description: nil)
      end
    end

    context 'when there is no version description' do
      let(:item_params) do
        { content_type: Cocina::Models::ObjectType.image, version_description: '', lock: cocina_object.lock }
      end

      before do
        allow(Searchers::AdminPolicyList).to receive(:call).and_return([])
        allow(Searchers::TitlesByDruid).to receive(:call) do |druids:|
          druids.index_with { |druid| DruidSupport.bare_druid_from(druid) }
        end
      end

      it 'renders the edit page without saving' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to have_http_status(:unprocessable_content)
        expect(Capybara.string(response.body)).to have_field('Version description')
        expect(Sdr::VersionService).not_to have_received(:open)
        expect(Sdr::Repository).not_to have_received(:update)
      end

      it 'keeps the chosen additional recipients' do
        create(:user, name: 'Jane Stanford', email_address: 'jlstan@stanford.edu').tap do |recipient|
          item_params[:recipient_ids] = [recipient.id.to_s]
        end

        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(Capybara.string(response.body))
          .to have_select('Additional recipients', visible: :all, selected: ['Jane Stanford (jlstan)'])
      end
    end

    context 'when the version is closed and nothing changed' do
      let(:open) { false }
      let(:item_params) { { version_description: 'Nothing really', lock: cocina_object.lock } }

      it 'neither opens a version nor saves' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(Sdr::VersionService).not_to have_received(:open)
        expect(Sdr::Repository).not_to have_received(:update)
        expect(Sdr::Repository).not_to have_received(:accession)
      end
    end

    context 'when the item was changed after the edit page was loaded' do
      let(:open) { false }
      let(:item_params) do
        { content_type: Cocina::Models::ObjectType.image, version_description: 'Changed type', lock: 'stale-lock' }
      end

      it 'redirects to the edit page with an error without saving' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(edit_item_path(druid))
        expect(flash[:danger]).to eq('This item was changed since you opened it. ' \
                                     'Review the current values and make your changes again.')
        expect(Sdr::VersionService).not_to have_received(:open)
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when the item has a mutable content' do
      let!(:content) do
        create(:content, :mutable, druid:, lock: cocina_object.lock, perform_ocr: true,
                                   ocr_languages: ['English'])
      end

      before do
        allow(Sdr::Repository).to receive(:update) { |cocina_object:, **| cocina_object.new(lock: 'updated-lock') }
      end

      it 'rebases the content onto the saved object' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(content.reload.lock).to eq('updated-lock')
      end

      context 'when depositing' do
        let(:commit) { ItemsController::DEPOSIT_VALUE }

        it 'starts accessioning with the OCR settings of the content and destroys the content' do
          patch "/items/#{druid}", params: { item: item_params, commit: }

          expect(Sdr::Repository).to have_received(:accession)
            .with(cocina_object: having_attributes(lock: 'updated-lock'), user_name: user.sunetid,
                  context: { runOCR: true, ocrLanguages: ['English'] })
          expect(Content.exists?(content.id)).to be false
        end
      end
    end

    context 'when the mutable content is staging' do
      before { create(:content, :mutable, druid:, lock: cocina_object.lock, staging_state: 'staging') }

      it 'redirects to the edit page with an error without saving' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(edit_item_path(druid))
        expect(flash[:danger]).to eq('Files for this item are being staged, discovered, or structured. ' \
                                     'Try again when that has finished.')
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when a Multi-Item Deposit is staging the item' do
      before { create(:content, :multi_item_deposit, druid:, lock: cocina_object.lock, staging_state: 'staging') }

      it 'redirects to the edit page with an error without saving' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(edit_item_path(druid))
        expect(flash[:danger]).to eq('Files for this item are being staged, discovered, or structured. ' \
                                     'Try again when that has finished.')
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when depositing stopped with a process in error' do
      let(:version_service) do
        version_service_double(editable?: false, assembly_stopped_with_error?: true,
                               version_description: 'Changed type')
      end

      it 'saves the draft' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(flash[:toast]).to eq('Item updated.')
        expect(Sdr::Repository).to have_received(:update)
      end

      context 'when depositing' do
        let(:commit) { ItemsController::DEPOSIT_VALUE }

        it 'redirects to the object page with a warning without saving' do
          patch "/items/#{druid}", params: { item: item_params, commit: }

          expect(response).to redirect_to(object_path(druid))
          expect(flash[:warning]).to eq("This item can't be deposited until the process in error is retried.")
          expect(Sdr::Repository).not_to have_received(:update)
          expect(Sdr::Repository).not_to have_received(:accession)
        end
      end
    end

    context 'when the version is not editable' do
      let(:open) { false }
      let(:editable) { false }

      it 'redirects to the object page with an error' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(object_path(druid))
        expect(flash[:danger]).to eq('Item is not editable.')
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end

    context 'when the user cannot edit the item' do
      before { Permission.permission_type_edit.destroy_all }

      it 'denies access without saving' do
        patch "/items/#{druid}", params: { item: item_params, commit: }

        expect(response).to redirect_to(root_path)
        expect(Sdr::Repository).not_to have_received(:update)
      end
    end
  end
end
