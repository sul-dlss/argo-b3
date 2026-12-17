# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Show collection' do
  include_context 'with show page object client'

  let(:druid) { 'druid:bb123cd4567' }
  let(:apo_druid) { 'druid:cc123cd4578' }

  let(:original_title) { 'My collection title' }
  let(:updated_title) { 'My updated collection title' }

  # Versions are tested in show_dro_spec so returning [].

  def build_solr_doc(title:, license_label: 'CC Attribution 4.0 International')
    {
      Search::Fields::ID => druid,
      Search::Fields::OBJECT_TYPES => ['collection'],
      Search::Fields::TITLE => title,
      Search::Fields::APO_DRUID => [apo_druid],
      Search::Fields::APO_TITLE => ['My APO'],
      Search::Fields::SOURCE_ID => 'googlebooks:stanford_36105114203446',
      Search::Fields::CATALOG_RECORD_ID => ['a6525053'],
      Search::Fields::LICENSE_LABEL => license_label,
      Search::Fields::ALL_TAGS => ['Registered By : jdoe', 'Remediated By : labtech', 'Ticket : TESTREQ-1'],
      Search::Fields::TICKETS => ['TESTREQ-1']
    }
  end

  def build_cocina_object(title:, access: {})
    build(:collection_with_metadata, id: druid, admin_policy_id: apo_druid)
      .new(
        description: {
          title: [{ value: title }],
          purl: 'https://purl.stanford.edu/bb123cd4567'
        },
        access:
      )
  end

  before do
    create(:permission, :read_unrestricted, workgroup: 'sdr:argo-access')
    create(:permission, :edit, workgroup: 'sdr:map-staff', target_druid: druid)

    allow(Sdr::WorkflowService).to receive(:workflows_for).and_return([]) # Workflows are tested in show_dro_spec.
    allow(PurlPreviewService).to receive(:call).and_return('<html><body><main><p>preview</p></main></body></html>')
    allow(Searchers::CollectionItemCount).to receive(:call).and_return(12)

    sign_in(create(:user))
  end

  it 'displays the collection' do
    # Defining the solr doc and cocina object inline because going to change the title to test refresh.
    allow(Sdr::Repository).to receive(:find_solr).and_return(build_solr_doc(title: original_title))
    allow(Sdr::Repository).to receive(:find).and_return(
      build_cocina_object(title: original_title, access: {
                            copyright: 'My copyright statement',
                            license: 'https://creativecommons.org/licenses/by/4.0/legalcode',
                            useAndReproductionStatement: 'My use statement'
                          })
    )

    visit "/objects/#{druid}"

    expect(page).to have_css('h1', text: original_title)
    expect(page).to have_css('.object-show.object-type-collection .object-type-badge', text: 'COLLECTION')

    # Status box
    expect(page).to have_css('h2', text: 'Registered')

    # Released to box
    expect(page).to have_css('h2', text: 'Not released')

    # Tabs
    expect(page).to have_css('.nav-link.active', text: 'Details')
    expect(page).to have_css('.nav-link', text: 'Events')
    expect(page).to have_css('.nav-link', text: 'Releases')
    expect(page).to have_css('.nav-link', text: 'Cocina JSON')
    expect(page).to have_css('.nav-link', text: 'SOLR doc')
    expect(page).to have_css('.nav-link', text: 'Description preview')
    expect(page).to have_css('.nav-link', text: 'Workflows')
    expect(page).to have_css('.nav-link', text: 'Versions')
    expect(page).to have_no_css('.nav-link', text: 'Files')
    expect(page).to have_no_css('.nav-link', text: 'Structure')
    expect(page).to have_no_css('.nav-link', text: 'Technical metadata')

    # PURL link in side nav
    expect(page).to have_link('View PURL page', href: "https://purl.stanford.edu/#{DruidSupport.bare_druid_from(druid)}")

    # Only APOs can register collections
    expect(page).to have_no_button('Register & deposit collection')
    expect(page).to have_no_button('Copy registration settings for')

    # Overview table
    expect(page).to have_css('table[id="overview-table"] caption', text: 'Overview')
    expect(page).to have_table_value('overview-table', 'Druid', 'bb123cd4567')
    within(find_table_value_cell('overview-table', 'Items in collection')) do
      expect(page).to have_link('View 12 items',
                                href: search_path(collection_druids: [druid], object_types: ['item']))
    end
    within(find_table_value_cell('access-table', 'APO')) do
      expect(page).to have_link('My APO', href: "/objects/#{apo_druid}")
      expect(page).to have_link('All objects with this APO',
                                href: search_path(admin_policy_druids: ['druid:cc123cd4578']))
    end

    # Access table
    expect(page).to have_css('h2', text: 'APO and rights')
    expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit APO and rights')
    expect(page).to have_table_value('access-table', 'Access rights', 'View: Dark')
    expect(page).to have_table_value('access-table', 'Copyright', 'My copyright statement')
    expect(page).to have_table_value('access-table', 'License', 'CC Attribution 4.0 International')
    expect(page).to have_table_value('access-table', 'Use and reproduction', 'My use statement')

    # Identifiers table
    expect(page).to have_table_value('identifiers-table', 'Source ID', 'googlebooks:stanford_36105114203446')
    within(find_table_value_cell('identifiers-table', 'FOLIO Instance HRID')) do
      expect(page).to have_text('a6525053')
      expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit description')
    end

    # Permissions table, visible to non-admins
    expect(page).to have_no_link('Edit permissions')
    within('#permissions-table tbody tr') do
      expect(page).to have_css('td', text: 'sdr:map-staff')
      expect(page).to have_css('td', text: 'Edit')
    end

    # Tags card
    within('.card', text: 'Tags') do
      expect(page).to have_css('li', text: 'Ticket : TESTREQ-1')
      expect(page).to have_css('li', text: 'Registered By : jdoe')
      expect(page).to have_css('li', text: 'Remediated By : labtech')
    end

    expect(page).to have_no_button('Download structural metadata')

    # Events tab
    click_button 'Events'
    expect(page).to have_css('#events-pane p', text: 'No events.')

    # Releases tab
    click_button 'Releases'
    expect(page).to have_css('#releases-pane p', text: 'No releases yet.')

    # Cocina model tab
    click_button 'Cocina JSON'
    expect_cocina_json_title(original_title)

    # PURL preview tab
    click_button 'Description preview'
    expect(page).to have_css('p', text: 'preview')
    expect(page).to have_link('View PURL page',
                              href: "https://purl.stanford.edu/#{DruidSupport.bare_druid_from(druid)}", count: 2)

    allow(Sdr::Repository).to receive(:find_solr)
      .and_return(build_solr_doc(title: updated_title, license_label: 'CC Zero 1.0'))
    allow(Sdr::Repository).to receive(:find)
      .and_return(build_cocina_object(title: updated_title, access: {
                                        view: 'world',
                                        copyright: 'My updated copyright statement',
                                        license: 'https://creativecommons.org/publicdomain/zero/1.0/legalcode',
                                        useAndReproductionStatement: 'My updated use statement'
                                      }).new(lock: 'def456'))

    expect(page).to have_css('h1', text: updated_title)

    click_button 'Details'
    expect(page).to have_table_value('access-table', 'Access rights', 'View: World')
    expect(page).to have_table_value('access-table', 'Copyright', 'My updated copyright statement')
    expect(page).to have_table_value('access-table', 'License', 'CC Zero 1.0')
    expect(page).to have_table_value('access-table', 'Use and reproduction', 'My updated use statement')

    click_button 'Cocina JSON'
    expect_cocina_json_title(updated_title)
  end
end
