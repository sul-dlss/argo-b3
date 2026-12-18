# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Dashboard' do
  let(:user) { create(:user) }
  let(:druid) { 'druid:bc123df4567' }
  let(:rendered_page) { Capybara.string(response.body) }

  context 'when unauthenticated' do
    it 'redirects to login' do
      get root_path

      expect(response).to redirect_to(login_path)
    end
  end

  context 'when authenticated' do
    before do
      sign_in(user)
    end

    it 'renders the dashboard' do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(rendered_page).to have_title('Argo dashboard | Argo B3', exact: true)
    end

    it 'shows the banner in the header, after the heading' do
      get root_path

      expect(rendered_page).to have_css('.dashboard-header h1 + [role="alert"]', text: 'Welcome to the new Argo')
    end

    it 'labels each navigation landmark distinctly' do
      get root_path

      labels = rendered_page.all('nav', visible: :all).pluck(:'aria-label')
      expect(labels).to include('Utility', 'browse')
      expect(labels).to all(be_present)
      expect(labels).to eq(labels.uniq)
    end

    context 'when the user has Multi-Item Deposits' do
      let!(:multi_item_deposit_actions) do
        Array.new(6) { |index| create(:multi_item_deposit_action, user:, updated_at: index.days.ago) }
      end
      let!(:other_user_multi_item_deposit_action) { create(:multi_item_deposit_action) }

      it 'lists the 5 most recently updated Multi-Item Deposits of the user' do
        get root_path

        expect(response).to have_http_status(:ok)
        expect(rendered_page.all('#multi-item-deposits-table tbody tr').pluck(:id))
          .to eq(multi_item_deposit_actions.take(5).map { |deposit| "row_multi_item_deposit_action_#{deposit.id}" })
        expect(rendered_page)
          .to have_no_css("tr#row_multi_item_deposit_action_#{other_user_multi_item_deposit_action.id}")
        expect(rendered_page).to have_link('View all multi-item deposits', href: '/multi_item_deposit_actions')
      end
    end

    context 'when the user has no Multi-Item Deposits' do
      before { create(:multi_item_deposit_action) }

      it 'does not render the Multi-Item Deposits table' do
        get root_path

        expect(response).to have_http_status(:ok)
        expect(rendered_page).to have_no_css('#multi-item-deposits-table')
      end
    end

    context 'when the user has recently updated Items', :solr do
      let!(:item_docs) do
        Array.new(6) do |index|
          create(:solr_item, last_updated_by: user.sunetid, last_updated_date: index.days.ago)
        end
      end
      let!(:other_user_item_doc) { create(:solr_item, last_updated_by: 'otheruser', last_updated_date: Time.zone.now) }
      let!(:collection_doc) do
        create(:solr_item, object_type: 'collection', last_updated_by: user.sunetid, last_updated_date: Time.zone.now)
      end
      let(:item_druids) { item_docs.take(5).map { |item_doc| item_doc.fetch(Search::Fields::ID) } }
      let(:objects_client) { instance_double(Dor::Services::Client::Objects) }

      before do
        create(:permission, :read_unrestricted, workgroup: user.groups.first)
        allow(Sdr::VersionService).to receive_messages(statuses: {}, new: version_service_double(closed?: true))
        allow(Dor::Services::Client).to receive(:objects).and_return(objects_client)
        # The first Item is In Error in DSA, though not in Solr.
        allow(objects_client).to receive(:workflow_errors) do |object_ids:|
          object_ids.index_with { |druid| druid == item_druids.first ? [build(:workflow_error)] : [] }
        end
      end

      it 'lists the 5 Items most recently updated by the user' do
        get root_path

        expect(response).to have_http_status(:ok)
        table = rendered_page.find('table#recent-drafts-and-deposits-table')
        expect(table.all('tbody tr td:first-child').map { |cell| cell.text.strip })
          .to eq(item_docs.take(5).map { |item_doc| item_doc.fetch(Search::Fields::TITLE) })
        expect(table).to have_no_text(other_user_item_doc.fetch(Search::Fields::TITLE))
        expect(table).to have_no_text(collection_doc.fetch(Search::Fields::TITLE))
        expect(table.all('tbody tr td:nth-child(4)').map { |cell| cell.text.strip })
          .to eq(%w[Error Deposited Deposited Deposited Deposited])
        expect(Sdr::VersionService).to have_received(:statuses).with(druids: item_druids)
        expect(objects_client).to have_received(:workflow_errors).with(object_ids: item_druids)
        expect(rendered_page).to have_link('View complete list of your recent drafts and deposits',
                                           href: search_items_path(last_updated_by: [user.sunetid],
                                                                   object_types: ['item'],
                                                                   sort: 'last_updated_date_desc'))
      end
    end

    context 'when the user has no recently updated Items', :solr do
      before do
        create(:permission, :read_unrestricted, workgroup: user.groups.first)
        create(:solr_item, last_updated_by: 'otheruser', last_updated_date: Time.zone.now)
        allow(Sdr::VersionService).to receive(:statuses)
      end

      it 'does not render the recent drafts and deposits table' do
        get root_path

        expect(response).to have_http_status(:ok)
        expect(rendered_page).to have_no_css('#recent-drafts-and-deposits-table')
        expect(rendered_page).to have_no_link('View complete list of your recent drafts and deposits')
        expect(Sdr::VersionService).not_to have_received(:statuses)
      end
    end

    context 'when objects have recently been viewed' do
      let(:recent_object_druids) do
        %w[
          druid:bc123df4567
          druid:df345hj6789
        ]
      end
      let(:version_service) do
        version_service_double(assembling?: false, accessioning?: false, closed?: false, open?: true, editable?: true,
                               version: 1)
      end
      let(:solr_doc_for) do
        lambda do |object_druid|
          {
            Search::Fields::ID => object_druid,
            Search::Fields::TITLE => "Title #{DruidSupport.bare_druid_from(object_druid)}",
            Search::Fields::OBJECT_TYPES => ['item'],
            Search::Fields::CONTENT_TYPES => ['book'],
            Search::Fields::ALL_TAGS => []
          }
        end
      end

      before do
        create(:permission, :read_unrestricted, workgroup: user.groups.first)

        allow(Sdr::Repository).to receive(:lock) { |druid:| "lock-#{druid}" }
        allow(Sdr::Repository).to receive(:find_solr) { |druid:| solr_doc_for.call(druid) }
        allow(Sdr::Repository).to receive(:find) { |druid:, **| build(:dro_with_metadata, id: druid) }
        allow(Sdr::Repository).to receive(:release_tags).and_return([])
        allow(Sdr::VersionService).to receive(:new).and_return(version_service)
        allow(Sdr::WorkflowService).to receive_messages(published?: false, process_errors: {})
        allow(Searchers::ItemByDruid).to receive(:call).and_return(
          recent_object_druids.map do |recent_object_druid|
            SearchResults::Item.new(solr_doc: solr_doc_for.call(recent_object_druid))
          end
        )
      end

      it 'displays objects only after their show pages have been visited' do
        # visit the dashboard and ensure we don't have our fixture objects in the recently viewed table
        get root_path
        recent_objects_table = response.parsed_body.at_css('table[aria-label="Recently viewed"]')
        recent_object_druids.each do |recent_object_druid|
          recent_object_title = "Title #{DruidSupport.bare_druid_from(recent_object_druid)}"
          expect(recent_objects_table.text).not_to include(recent_object_title)

          # now view the object
          get object_path(recent_object_druid)
        end

        # Back to dashboard, check to see if objects we viewed are now in the recently viewed table on the dashboard
        get root_path
        recent_objects_table = response.parsed_body.at_css('table[aria-label="Recently viewed"]')
        recent_object_druids.each do |recent_object_druid|
          recent_object_title = "Title #{DruidSupport.bare_druid_from(recent_object_druid)}"
          expect(recent_objects_table.text).to include(recent_object_title)
        end
      end
    end
  end

  describe 'Register and deposit sections' do
    context 'when signed in as a regular user' do
      before do
        sign_in(user)
        get root_path
      end

      it 'renders the sections and tables with disabled register buttons' do
        expect(rendered_page).to have_css('h1', text: 'Argo dashboard')

        expect(rendered_page).to have_css('h2', text: 'Register and deposit single object')
        expect(rendered_page).to have_button('Item', class: 'disabled', disabled: true)
        expect(rendered_page).to have_button('Collection', class: 'disabled', disabled: true)
        expect(rendered_page).to have_button('APO', class: 'disabled', disabled: true)
        expect(rendered_page).to have_button('Agreement', class: 'disabled', disabled: true)

        expect(rendered_page).to have_css('h2', text: 'Register or deposit multiple items')
        expect(rendered_page).to have_button('Register multiple items (via CSV)', class: 'disabled', disabled: true)
        expect(rendered_page).to have_css('a.disabled', exact_text: 'Register multiple items')
        expect(rendered_page).to have_css('.disabled', exact_text: 'Deposit multiple items')

        expect(rendered_page).to have_css('table[aria-label="Recently viewed"]')
        expect(rendered_page).to have_css('table[aria-label="Pinned searches"]')
        expect(rendered_page).to have_css('table[aria-label="Pinned items"]')
        expect(rendered_page).to have_css('table[aria-label="Pinned collections"]')
        expect(rendered_page).to have_css('table[aria-label="Pinned APOs"]')
        expect(rendered_page).to have_css('table[aria-label="Pinned virtual objects"]')
      end
    end

    context 'when signed in as a user with edit permission' do
      let(:workgroup) { 'sdr:test-workgroup' }

      before do
        create(:permission, :edit, workgroup:)
        sign_in(create(:user, groups: [workgroup]))
        get root_path
      end

      it 'enables the Item, Collection, Register multiple items, and Deposit multiple items buttons' do
        expect(rendered_page).to have_link('Item', href: new_item_path)
        expect(rendered_page).to have_no_css('a.disabled', text: 'Item')

        expect(rendered_page).to have_link('Collection', href: new_collection_path)
        expect(rendered_page).to have_no_css('a.disabled', text: 'Collection')

        expect(rendered_page).to have_link('Register multiple items', href: new_multiple_item_path)
        expect(rendered_page).to have_no_css('a.disabled', exact_text: 'Register multiple items')

        expect(rendered_page).to have_css("form[action='#{multi_item_deposit_actions_path}'][method='post']",
                                          text: 'Deposit multiple items')
        expect(rendered_page).to have_no_css('.disabled', exact_text: 'Deposit multiple items')

        expect(rendered_page).to have_button('Agreement', class: 'disabled', disabled: true)
      end
    end

    context 'when signed in as a user with edit permission for the ur APO' do
      let(:workgroup) { 'sdr:test-workgroup' }

      before do
        create(:permission, :edit, workgroup:, target_druid: Settings.ur_apo_druid)
        sign_in(create(:user, groups: [workgroup]))
        get root_path
      end

      it 'enables the Agreement button' do
        expect(rendered_page).to have_link('Agreement', href: new_agreement_path)
        expect(rendered_page).to have_no_css('a.disabled', text: 'Agreement')
      end
    end

    context 'when signed in as an admin user' do
      before do
        sign_in(create(:user, :admin))
        get root_path
      end

      it 'enables the APO button' do
        expect(rendered_page).to have_link('APO', href: new_apo_path)
        expect(rendered_page).to have_no_css('a.disabled', exact_text: 'APO')
      end
    end
  end

  describe 'Admin section' do
    let(:admin_section) { rendered_page.find('h2', exact_text: 'Admin').find(:xpath, '..') }

    context 'when signed in as an admin who is not impersonating' do
      let(:admin_user) { create(:user, :admin) }

      before do
        sign_in(admin_user)
        get root_path
      end

      it 'renders the Admin section with an enabled Impersonate button' do
        expect(admin_section).to have_css("form[action='#{admin_workgroup_permissions_path}'] button",
                                          text: 'Manage permissions')
        expect(admin_section).to have_css("form[action='#{admin_impersonate_path}'] button", text: 'Impersonate')
        expect(admin_section).to have_no_css('.disabled', text: 'Impersonate')
      end
    end

    context 'when signed in as an admin who is impersonating an admin group' do
      let(:admin_user) { create(:user, :admin) }

      before do
        sign_in(admin_user)
        patch admin_impersonate_path, params: { impersonation: { workgroups: [AuthenticationHelpers::ADMIN_GROUP] } }
        get root_path
      end

      it 'renders the Admin section with a disabled Impersonate button' do
        expect(admin_section).to have_css("form[action='#{admin_workgroup_permissions_path}'] button",
                                          text: 'Manage permissions')
        expect(admin_section).to have_css("form[action='#{admin_impersonate_path}'] button.disabled",
                                          text: 'Impersonate')
      end
    end

    context 'when signed in as an admin who is impersonating a non-admin group' do
      let(:admin_user) { create(:user, :admin, groups: [AuthenticationHelpers::ADMIN_GROUP, 'sdr:map-staff']) }

      before do
        sign_in(admin_user)
        patch admin_impersonate_path, params: { impersonation: { workgroups: ['sdr:map-staff'] } }
        get root_path
      end

      it 'does not render the Admin section' do
        expect(rendered_page).to have_no_css('h2', exact_text: 'Admin')
        expect(rendered_page).to have_no_button('Manage permissions')
      end
    end

    context 'when signed in as a non-admin' do
      before do
        sign_in(user)
        get root_path
      end

      it 'does not render the Admin section' do
        expect(rendered_page).to have_no_css('h2', exact_text: 'Admin')
        expect(rendered_page).to have_no_button('Manage permissions')
      end
    end
  end

  describe 'POST /go_to_druid' do
    before do
      sign_in(user)
      allow(Sdr::Repository).to receive(:lock).with(druid:).and_return('abc123')
    end

    it 'redirects to the object when given a prefixed druid' do
      post go_to_druid_path, params: { go_to_druid: { druid: } }

      expect(response).to redirect_to(object_path(druid))
      expect(Sdr::Repository).to have_received(:lock).with(druid:)
    end

    it 'redirects to the object when given an unprefixed druid' do
      post go_to_druid_path, params: { go_to_druid: { druid: 'bc123df4567' } }

      expect(response).to redirect_to(object_path(druid))
      expect(Sdr::Repository).to have_received(:lock).with(druid:)
    end

    context 'when the druid does not exist' do
      before do
        allow(Sdr::Repository).to receive(:lock).with(druid:).and_raise(Sdr::Repository::NotFoundResponse)
      end

      it 'renders a validation error' do
        post go_to_druid_path, params: { go_to_druid: { druid: } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('does not exist')
      end
    end

    context 'when the druid is invalid' do
      it 'renders a validation error without looking up the object' do
        post go_to_druid_path, params: { go_to_druid: { druid: 'not-a-druid' } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('is not a valid druid')
        expect(Sdr::Repository).not_to have_received(:lock)
      end
    end

    context 'when the form params are missing' do
      it 'responds with a bad request' do
        post go_to_druid_path

        expect(response).to have_http_status(:bad_request)
        expect(Sdr::Repository).not_to have_received(:lock)
      end
    end
  end
end
