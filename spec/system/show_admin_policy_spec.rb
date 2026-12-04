# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Show APO' do
  include_context 'with show page object client'

  let(:druid) { 'druid:bb123cd4567' }
  let(:apo_druid) { 'druid:cc123cd4578' }
  let(:agreement_druid) { 'druid:dd123fg4567' }
  let(:agreement_title) { 'My agreement' }

  let(:original_title) { 'My APO title' }
  let(:updated_title) { 'My updated APO title' }

  # Versions are tested in show_dro_spec so returning [].

  let(:version_status) do
    instance_double(Dor::Services::Client::ObjectVersion::VersionStatus, assembling?: false, accessioning?: true,
                                                                         closed?: true, openable?: false,
                                                                         closeable?: false,
                                                                         version_description: 'Initial version')
  end
  let(:object_counts) do
    Searchers::AdminPolicyObjectCounts::Result.new(item_count: 12, collection_count: 12)
  end

  def build_solr_doc(title:)
    {
      Search::Fields::ID => druid,
      Search::Fields::OBJECT_TYPES => ['APO'],
      Search::Fields::TITLE => title,
      Search::Fields::APO_DRUID => [apo_druid],
      Search::Fields::APO_TITLE => ['My APO'],
      Search::Fields::AGREEMENT_DRUID => agreement_druid,
      Search::Fields::AGREEMENT_TITLE => agreement_title,
      Search::Fields::ALL_TAGS => ['Registered By : jdoe', 'Remediated By : labtech', 'Ticket : TESTREQ-1'],
      Search::Fields::TICKETS => ['TESTREQ-1']
    }
  end

  def build_cocina_object(title:)
    build(:admin_policy_with_metadata, id: druid, admin_policy_id: apo_druid)
      .new(
        description: {
          title: [{ value: title }],
          purl: 'https://purl.stanford.edu/bb123cd4567'
        }
      )
  end

  before do
    create(:permission, :read_unrestricted, workgroup: 'sdr:argo-access')
    create(:permission, :edit, workgroup: 'sdr:map-staff', target_druid: druid)

    allow(Sdr::WorkflowService).to receive(:workflows_for).and_return([]) # Workflows are tested in show_dro_spec.
    allow(Searchers::AdminPolicyObjectCounts).to receive(:call).and_return(object_counts)

    sign_in(create(:user))
  end

  it 'displays the APO' do
    # Defining the solr doc and cocina object inline because going to change the title to test refresh.
    allow(Sdr::Repository).to receive(:find_solr).and_return(build_solr_doc(title: original_title))
    allow(Sdr::Repository).to receive(:find).and_return(build_cocina_object(title: original_title))

    visit "/objects/#{druid}"

    expect(page).to have_css('h1', text: original_title)
    expect(page).to have_css('.object-show.object-type-apo .object-type-badge', text: 'APO')

    # Status box
    expect(page).to have_css('h2', text: 'Depositing...')
    expect(page).to have_text('Actions unavailable until deposit is complete.')

    # Agreement box
    within('.show-box', text: 'Agreement') do
      expect(page).to have_css('h2', text: 'Agreement')
      expect(page).to have_link(agreement_title, href: "/objects/#{agreement_druid}")
      # Disabled, since the user cannot edit the APO.
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit agreement')
    end

    # No PURL link for admin policies
    expect(page).to have_no_link('View PURL page')

    # Register & deposit collection is disabled, since the user cannot edit the APO.
    within('form[action="/collections/new"]') do
      expect(page).to have_field('apo_druid', type: :hidden, with: druid)
      expect(page).to have_button('Register & deposit collection', disabled: true)
    end

    # No released to box for admin policies
    expect(page).to have_no_css('h2', text: 'Released to')
    expect(page).to have_no_css('h2', text: 'Not released')

    # Tabs
    expect(page).to have_css('.nav-link.active', text: 'Details')
    expect(page).to have_css('.nav-link', text: 'Events')
    expect(page).to have_no_css('.nav-link', text: 'Releases')
    expect(page).to have_css('.nav-link', text: 'Cocina JSON')
    expect(page).to have_css('.nav-link', text: 'SOLR doc')
    expect(page).to have_no_css('.nav-link', text: 'Description preview')
    expect(page).to have_css('.nav-link', text: 'Workflows')
    expect(page).to have_css('.nav-link', text: 'Versions')
    expect(page).to have_no_css('.nav-link', text: 'Files')
    expect(page).to have_no_css('.nav-link', text: 'Structure')
    expect(page).to have_no_css('.nav-link', text: 'Technical metadata')

    # Overview table
    expect(page).to have_css('table[id="overview-table"] caption', text: 'Overview')
    expect(page).to have_table_value('overview-table', 'Druid', 'bb123cd4567')
    within(find_table_value_cell('overview-table', 'Agreement')) do
      expect(page).to have_link(agreement_title, href: "/objects/#{agreement_druid}")
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit agreement')
    end
    expect(page).to have_css('#access-table caption a.disabled[aria-disabled="true"]',
                             text: 'Edit default object rights')
    # Admin only
    expect(page).to have_no_link('Edit permissions')
    expect(find_table('overview-table')).to have_no_css('th', text: 'Access rights')
    within(find_table_value_cell('overview-table', 'Collections governed by APO')) do
      expect(page).to have_link('View 12 collections',
                                href: search_path(admin_policy_druids: [druid], object_types: ['collection']))
    end
    within(find_table_value_cell('overview-table', 'Items governed by APO')) do
      expect(page).to have_link('View 12 items',
                                href: search_path(admin_policy_druids: [druid], object_types: ['item']))
    end

    # Permissions table, visible to non-admins
    within('#permissions-table tbody tr') do
      expect(page).to have_css('td', text: 'sdr:map-staff')
      expect(page).to have_css('td', text: 'Edit')
    end

    # Tags card
    within('.card', text: 'Tags') do
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Manage tags')
      expect(page).to have_css('li', text: 'Ticket : TESTREQ-1')
      expect(page).to have_css('li', text: 'Registered By : jdoe')
      expect(page).to have_css('li', text: 'Remediated By : labtech')
    end

    # Events tab
    click_button 'Events'
    expect(page).to have_css('#events-pane p', text: 'No events.')

    # Cocina model tab
    click_button 'Cocina JSON'
    expect_cocina_json_title(original_title)

    allow(Sdr::Repository).to receive(:find_solr).and_return(build_solr_doc(title: updated_title))
    allow(Sdr::Repository).to receive(:find).and_return(build_cocina_object(title: updated_title).new(lock: 'def456'))

    expect(page).to have_css('h1', text: updated_title)
    expect_cocina_json_title(updated_title)
  end

  context 'when the user can edit the APO' do
    before { create(:permission, :edit, workgroup: 'sdr:argo-access', target_druid: druid) }

    it 'enables Register & deposit collection' do
      allow(Sdr::Repository).to receive_messages(find_solr: build_solr_doc(title: original_title),
                                                 find: build_cocina_object(title: original_title))

      visit "/objects/#{druid}"

      expect(page).to have_button('Register & deposit collection', disabled: false)
    end
  end

  context 'when the user can edit the APO and its version is editable' do
    let(:version_status) do
      instance_double(Dor::Services::Client::ObjectVersion::VersionStatus, assembling?: false, accessioning?: false,
                                                                           closed?: false, openable?: false,
                                                                           closeable?: true, open?: true,
                                                                           discardable?: true, version: 1,
                                                                           version_description: 'Initial version')
    end

    before { create(:permission, :edit, workgroup: 'sdr:argo-access', target_druid: druid) }

    it 'enables the Edit APO pencils and the Manage tags pencil' do
      allow(Sdr::Repository).to receive_messages(find_solr: build_solr_doc(title: original_title),
                                                 find: build_cocina_object(title: original_title))

      visit "/objects/#{druid}"

      within('.show-box', text: 'Agreement') do
        expect(page).to have_link('Edit agreement', href: "/apos/#{druid}/edit")
      end
      within('.show-box', text: 'Tags') do
        expect(page).to have_link('Manage tags', href: "/objects/#{druid}/tags/edit")
      end
      within(find_table_value_cell('overview-table', 'Agreement')) do
        expect(page).to have_link('Edit agreement', href: "/apos/#{druid}/edit")
      end
      within('#access-table caption') do
        expect(page).to have_link('Edit default object rights', href: "/apos/#{druid}/edit")
      end
      expect(page).to have_no_link('Edit permissions')
    end
  end

  context 'when the user is an admin' do
    before { sign_in(create(:user, :admin)) }

    it 'shows the Edit permissions pencil' do
      allow(Sdr::Repository).to receive_messages(find_solr: build_solr_doc(title: original_title),
                                                 find: build_cocina_object(title: original_title))

      visit "/objects/#{druid}"

      expect(page).to have_link('Edit permissions', href: "/admin/objects/#{druid}/permissions")
    end
  end
end
