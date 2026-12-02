# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Show item' do
  include_context 'with show page object client'

  let(:druid) { 'druid:bb123cd4567' }
  let(:apo_druid) { 'druid:cc123cd4578' }
  let(:collection_druid) { 'druid:dd123cd4589' }

  let(:original_title)  { 'My title' }
  let(:updated_title)   { 'My updated title' }

  let(:registration_workflow) do
    xml = <<~XML
      <workflow id="registrationWF">
        <process version="1" note="" lifecycle="registered" laneId="low" elapsed="" attempts="0" datetime="2022-04-18T08:32:40+00:00" context="" status="completed" name="register"/>
      </workflow>
    XML
    Dor::Services::Response::Workflow.new(xml:)
  end

  let(:version_status) do
    instance_double(Dor::Services::Client::ObjectVersion::VersionStatus, assembling?: false, accessioning?: false,
                                                                         closed?: true, version: 2,
                                                                         openable?: true, closeable?: false,
                                                                         version_description: 'Fixed the title')
  end
  let(:milestone_date) { true }
  # More event types than Tom Select lists by default (50), so that the last one is only listed if all are.
  let(:event_types) { (1..50).map { |n| "other_event_#{n}" } + %w[publishing_complete version_open] }
  let(:events) do
    [
      Dor::Services::Client::Events::Event.new(event_type: 'publishing_complete', data: {},
                                               timestamp: '2021-03-31T21:01:20.000Z'),
      Dor::Services::Client::Events::Event.new(event_type: 'version_open',
                                               data: { 'version' => '2', 'who' => 'jdoe',
                                                       'description' => 'Fix title',
                                                       'request' => { 'type' => 'dro' } },
                                               timestamp: '2021-03-31T20:23:30.000Z')
    ]
  end
  let(:version_inventory) do
    [
      Dor::Services::Client::ObjectVersion::Version.new(versionId: 1, message: 'Initial version', cocina: false),
      Dor::Services::Client::ObjectVersion::Version.new(versionId: 2, message: 'Second version', cocina: true)
    ]
  end

  let(:user_version_inventory) do
    [
      Dor::Services::Client::UserVersion::Version.new(version: 1, userVersion: 1, head: false, withdrawable: true),
      Dor::Services::Client::UserVersion::Version.new(version: 2, userVersion: 2, head: true)
    ]
  end

  let(:milestones) do
    [
      { milestone: 'registered', at: '2020-02-28 20:23:30 +0000', version: '1' },
      { milestone: 'submitted', at: '2020-02-28 20:23:35 +0000', version: '1' },
      { milestone: 'described', at: '2020-02-28 20:57:36 +0000', version: '1' },
      { milestone: 'published', at: '2020-02-28 21:01:20 +0000', version: '1' },
      { milestone: 'deposited', at: '2020-02-28 21:01:51 +0000', version: '1' },
      { milestone: 'accessioned', at: '2020-02-28 21:02:03 +0000', version: '1' },
      { milestone: 'opened', at: '2021-03-31 20:23:30 +0000', version: '2' },
      { milestone: 'submitted', at: '2021-03-31 20:23:35 +0000', version: '2' },
      { milestone: 'described', at: '2021-03-31 20:57:36 +0000', version: '2' },
      { milestone: 'published', at: '2021-03-31 21:01:20 +0000', version: '2' },
      { milestone: 'deposited', at: '2021-03-31 21:01:51 +0000', version: '2' },
      { milestone: 'accessioned', at: '2021-03-31 21:02:03 +0000', version: '2' }
    ]
  end

  let(:release_tags) do
    [
      Dor::Services::Client::ReleaseTag.new(to: 'Searchworks', what: 'self', release: true,
                                            date: '2026-08-01T21:02:03Z'),
      Dor::Services::Client::ReleaseTag.new(to: 'PURL sitemap', what: 'self', release: true,
                                            date: '2026-08-01T21:02:03Z')
    ]
  end

  def build_solr_doc(title:, last_deposited: '2026-07-26', license_label: 'CC Attribution 4.0 International')
    {
      Search::Fields::ID => druid,
      Search::Fields::OBJECT_TYPES => ['item'],
      Search::Fields::TITLE => title,
      Search::Fields::APO_DRUID => [apo_druid],
      Search::Fields::APO_TITLE => ['My APO'],
      Search::Fields::COLLECTION_DRUIDS => [collection_druid],
      Search::Fields::COLLECTION_TITLES => ['My Collection'],
      Search::Fields::FIRST_SHELVED_IMAGE => 'rr624wq8610_00_0001.jp2',
      Search::Fields::SOURCE_ID => 'googlebooks:stanford_36105114203446',
      Search::Fields::CATALOG_RECORD_ID => ['a6525053'],
      Search::Fields::BARCODES => ['bb123cd4567'],
      Search::Fields::DOI => 'https://doi.org/10.5072/bb123cd4567',
      Search::Fields::CONTENT_TYPES => ['book'],
      Search::Fields::STATUS => 'v2 deposited',
      Search::Fields::HUMAN_PRESERVED_SIZE => '30 MB',
      Search::Fields::LICENSE_LABEL => license_label,
      Search::Fields::FORMATTED_REGISTERED_EARLIEST_DATE => '2025-01-08',
      Search::Fields::FORMATTED_DEPOSITED_LATEST_DATE => last_deposited,
      Search::Fields::FORMATTED_EMBARGO_RELEASE_DATE => '2040-06-15 12:00:00 PM',
      Search::Fields::ALL_TAGS => ['Registered By : jdoe', 'Remediated By : labtech', 'Ticket : TESTREQ-1'],
      Search::Fields::TICKETS => ['TESTREQ-1']
    }
  end

  def build_cocina_object(title:, access: {}, part_label: 'Part 1', sort_key: '001')
    file_access = { view: access.fetch(:view, 'dark'), download: access.fetch(:download, 'none') }
    file_shelve = file_access[:view] != 'dark'

    build(:dro_with_metadata, id: druid, admin_policy_id: apo_druid)
      .new(
        identification: {
          sourceId: 'googlebooks:stanford_36105114203446',
          catalogLinks: [
            {
              catalog: 'folio',
              catalogRecordId: 'a6525053',
              refresh: true,
              partLabel: part_label,
              sortKey: sort_key
            }.compact
          ]
        },
        structural: {
          isMemberOf: [collection_druid],
          contains: [
            {
              type: Cocina::Models::FileSetType.file,
              externalIdentifier: 'https://cocina.sul.stanford.edu/fileSet/1',
              label: 'Object 1',
              version: 1,
              structural: {
                contains: [
                  {
                    type: Cocina::Models::ObjectType.file,
                    externalIdentifier: 'https://cocina.sul.stanford.edu/file/1',
                    label: 'File 1',
                    filename: 'rr624wq8610_00_0001.jp2',
                    version: 1,
                    hasMessageDigests: [],
                    access: file_access,
                    administrative: { publish: true, sdrPreserve: true, shelve: file_shelve }
                  }
                ]
              }
            }
          ]
        },
        description: {
          title: [{ value: title }],
          purl: 'https://purl.stanford.edu/bb123cd4567'
        },
        access:
      )
  end

  def build_accession_workflow(complete: false) # rubocop:disable Metrics/MethodLength
    xml = <<~XML
      <workflow id="accessionWF">
        <process version="1" note="" lifecycle="submitted" laneId="low" elapsed="" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="completed" name="start-accession"/>
        <process version="1" note="No descMetadata.xml was provided" lifecycle="described" laneId="low" elapsed="0.102" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="skipped" name="descriptive-metadata"/>
        <process version="1" note="No contentMetadata.xml was provided" lifecycle="" laneId="low" elapsed="0.551" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="skipped" name="content-metadata"/>
        <process version="1" note="Completed by technical-metadata-service on dor-techmd-worker-prod-a.stanford.edu." lifecycle="" laneId="low" elapsed="1.525" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="completed" name="technical-metadata"/>
        <process version="1" note="Completed Job 10476358 on dor-services-app" lifecycle="" laneId="low" elapsed="1.0" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="completed" name="shelve"/>
        <process version="1" note="Completed Job 10476361 on dor-services-app" lifecycle="published" laneId="low" elapsed="1.0" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="completed" name="publish"/>
        <process version="1" note="Object does not have a DOI" lifecycle="" laneId="low" elapsed="0.405" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="skipped" name="update-doi"/>
        <process version="1" note="Completed Job 10476363 on dor-services-app" lifecycle="" laneId="low" elapsed="1.0" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="completed" name="sdr-ingest-transfer"/>
        <process version="1" note="preservationIngestWF completed on preservation-robots1-prod.stanford.edu" lifecycle="deposited" laneId="low" elapsed="1.0" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="completed" name="sdr-ingest-received"/>
        <process version="1" note="common-accessioning-prod-c.stanford.edu" lifecycle="" laneId="low" elapsed="0.37" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="completed" name="reset-workspace"/>
        <process version="1" note="common-accessioning-prod-c.stanford.edu" lifecycle="accessioned" laneId="low" elapsed="1.454" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="completed" name="end-accession"/>
        <process version="2" activeVersion="true" note="" lifecycle="submitted" laneId="default" elapsed="" attempts="0" datetime="2023-06-21T17:36:18+00:00" context="" status="completed" name="start-accession"/>
        <process version="2" activeVersion="true" note="No descMetadata.xml was provided" lifecycle="described" laneId="default" elapsed="0.008" attempts="0" datetime="2023-06-21T17:36:19+00:00" context="" status="skipped" name="descriptive-metadata"/>
        <process version="2" activeVersion="true" note="No contentMetadata.xml was provided" lifecycle="" laneId="default" elapsed="0.102" attempts="0" datetime="2023-06-21T17:36:19+00:00" context="" status="skipped" name="content-metadata"/>
        <process version="2" activeVersion="true" note="change is metadata-only" lifecycle="" laneId="default" elapsed="0.102" attempts="0" datetime="2023-06-21T17:36:19+00:00" context="" status="skipped" name="technical-metadata"/>
        <process version="2" activeVersion="true" note="Completed Job 21618100 on dor-services-app" lifecycle="" laneId="default" elapsed="1.0" attempts="0" datetime="2023-06-21T17:36:20+00:00" context="" status="completed" name="shelve"/>
        <process version="2" activeVersion="true" note="Completed Job 21618111 on dor-services-app" lifecycle="published" laneId="default" elapsed="1.0" attempts="0" datetime="2023-06-21T17:36:21+00:00" context="" status="completed" name="publish"/>
        <process version="2" activeVersion="true" note="Object does not have a DOI" lifecycle="" laneId="default" elapsed="0.111" attempts="0" datetime="2023-06-21T17:36:22+00:00" context="" status="skipped" name="update-doi"/>
        <process version="2" activeVersion="true" note="Completed Job 21618118 on dor-services-app" lifecycle="" laneId="default" elapsed="1.0" attempts="0" datetime="2023-06-21T17:36:23+00:00" context="" status="completed" name="sdr-ingest-transfer"/>
        <process version="2" activeVersion="true" note="" errorMessage="#{'Bag validation failed' unless complete}" lifecycle="deposited" laneId="default" elapsed="1.0" attempts="0" datetime="2023-06-21T17:36:27+00:00" context="" status="#{complete ? 'completed' : 'error'}" name="sdr-ingest-received"/>
        <process version="2" activeVersion="true" note="" lifecycle="" laneId="default" elapsed="0.197" attempts="0" datetime="2023-06-21T17:36:27+00:00" context="" status="#{complete ? 'completed' : 'started'}" name="reset-workspace"/>
        <process version="2" activeVersion="true" note="" lifecycle="accessioned" laneId="default" elapsed="1.0" attempts="0" datetime="2023-06-21T17:36:28+00:00" context="" status="#{complete ? 'completed' : 'waiting'}" name="end-accession"/>
      </workflow>
    XML
    Dor::Services::Response::Workflow.new(xml:)
  end

  before do
    create(:permission, :read_unrestricted, workgroup: 'sdr:argo-access')

    allow(PurlPreviewService).to receive(:call).and_return('<html><body><main><p>preview</p></main></body></html>')
    allow(Sdr::TechnicalMetadata).to receive(:find)
      .and_return({ 'druid' => druid, 'filename' => 'rr624wq8610_00_0001.jp2', 'mimetype' => 'image/jp2' })

    sign_in(create(:user))
    set_last_search_cookie
  end

  it 'displays the object' do
    create(:permission, :edit, workgroup: 'sdr:argo-access', target_druid: druid)

    # Defining the solr doc and cocina object inline because going to change the title to test refresh.
    allow(Sdr::Repository).to receive(:find_solr).and_return(build_solr_doc(title: original_title))
    allow(Sdr::Repository).to receive(:publish)
    allow(Sdr::Repository).to receive(:find).and_return(
      build_cocina_object(title: original_title, access: {
                            copyright: 'My copyright statement',
                            license: 'https://creativecommons.org/licenses/by/4.0/legalcode',
                            useAndReproductionStatement: 'My use statement',
                            embargo: {
                              releaseDate: DateTime.parse('2040-06-15T19:00:00Z'),
                              view: 'world',
                              download: 'world'
                            }
                          })
    )
    allow(Sdr::WorkflowService).to receive(:workflows_for).and_return([registration_workflow,
                                                                       build_accession_workflow])

    visit "/objects/#{druid}"

    expect(page).to have_title("#{original_title} | Argo B3", exact: true)
    expect(page).to have_css('h1', text: original_title)
    expect(page).to have_css('.object-show.object-type-item .object-type-badge', text: 'ITEM')
    expect(page).to have_css('.embargo-banner.bg-black.text-white p.h2', text: 'Embargoed until 2040-06-15')

    # Status box
    expect(page).to have_css('h2', text: 'Deposited')
    expect(page).to have_css('h2 i.bi-check-circle-fill')
    expect(page).to have_link('Edit item', href: "/items/#{druid}/edit")

    # Released to box
    expect(page).to have_css('h2', text: 'Released to')
    expect(page).to have_link('Searchworks', href: 'https://searchworks.stanford.edu/view/a6525053')
    expect(page).to have_link('Search engines', href: "https://purl.stanford.edu/#{DruidSupport.bare_druid_from(druid)}")

    expect(page).to have_link('← Search results', href: /search\?page=5&query=test/)

    # Tabs
    expect(page).to have_css('.nav-link.active', text: 'Overview')
    expect(page).to have_css('.nav-link', text: 'Workflows')
    expect(page).to have_css('.nav-link', text: 'Versions')
    expect(page).to have_css('.nav-link', text: 'Events')
    expect(page).to have_css('.nav-link', text: 'Releases')
    expect(page).to have_css('.nav-link', text: 'Files')
    expect(page).to have_css('.nav-link', text: 'Structure')
    expect(page).to have_css('.nav-link', text: 'Description preview')
    expect(page).to have_css('.nav-link', text: 'Cocina JSON')
    expect(page).to have_css('.nav-link', text: 'SOLR doc')

    # Overview table
    expect(page).to have_table_caption('overview-table', 'Overview')
    expect(page).to have_table_value('overview-table', 'Druid', 'bb123cd4567')
    expect(page).to have_table_value('overview-table', 'Content type', 'Book')
    expect(page).to have_table_value('overview-table', 'Status', 'v2 deposited')
    expect(page).to have_table_value('overview-table', 'Preservation size', '30 MB')
    expect(page).to have_table_value('overview-table', 'Registered', '2025-01-08')
    expect(page).to have_table_value('overview-table', 'Last deposited', '2026-07-26')

    # APO, Collection, Rights table
    expect(page).to have_table_caption('apo-collection-rights-table', 'APO, collection, rights')
    within(find_table_value_cell('apo-collection-rights-table', 'APO')) do
      expect(page).to have_link('My APO', href: "/objects/#{apo_druid}")
      expect(page).to have_link('All objects with this APO',
                                href: search_path(admin_policy_druids: ['druid:cc123cd4578']))
    end
    within(find_table_value_cell('apo-collection-rights-table', 'Collection')) do
      expect(page).to have_link('My Collection', href: "/objects/#{collection_druid}")
      expect(page).to have_link('All objects with this collection',
                                href: search_path(collection_druids: ['druid:dd123cd4589']))
    end
    # Only agreements count the APOs with them
    expect(find_table('apo-collection-rights-table')).to have_no_css('th', text: 'APOs with agreement')

    # Thumbnail
    expect(page).to have_css('img.thumbnail', visible: :all)

    # PURL link in side nav
    expect(page).to have_link('View PURL page', href: "https://purl.stanford.edu/#{DruidSupport.bare_druid_from(druid)}")

    # Only APOs can register collections
    expect(page).to have_no_button('Register & deposit collection')
    # Copying registration settings needs edit permission on the item's APO and collections, which the user lacks
    expect(page).to have_button('Copy registration settings for', disabled: true)

    # Identification table
    expect(page).to have_table_caption('identification-table', 'Identification')
    expect(page).to have_table_value('identification-table', 'Druid', druid)
    expect(page).to have_table_value('identification-table', 'Source ID', 'googlebooks:stanford_36105114203446')
    expect(page).to have_table_value('identification-table', 'Folio Instance HRID', 'a6525053')
    expect(page).to have_table_value('identification-table', 'Barcode', 'bb123cd4567')
    expect(page).to have_table_value('identification-table', 'DOI', 'https://doi.org/10.5072/bb123cd4567')

    # Access rows
    expect(page).to have_table_value('apo-collection-rights-table', 'Access rights', 'View: Dark, Download: None')
    expect(page).to have_table_value('apo-collection-rights-table', 'License', 'CC Attribution 4.0 International')
    expect(page).to have_table_value('apo-collection-rights-table', 'Embargo',
                                     '2040-06-15 - View: World, Download: World')

    # Folio table
    expect(page).to have_table_caption('serials-table', 'Serials')
    expect(page).to have_table_value('serials-table', 'Part label', 'Part 1')
    expect(page).to have_table_value('serials-table', 'Sort key', '001')

    # Use and reproduction / Copyright cards
    within('.card', text: 'Use and reproduction') do
      expect(page).to have_css('.card-text', text: 'My use statement')
    end
    within('.card', text: 'Copyright') do
      expect(page).to have_css('.card-text', text: 'My copyright statement')
    end

    # Tags card
    within('.card', text: 'Tags') do
      expect(page).to have_css('li', text: 'Ticket : TESTREQ-1')
      expect(page).to have_css('li', text: 'Registered By : jdoe')
      expect(page).to have_css('li', text: 'Remediated By : labtech')
    end

    expect(page).to have_button('Download structural metadata')

    # Cocina model tab
    click_button 'Cocina JSON'
    expect_cocina_json_title(original_title)

    # Workflows tab
    click_button 'Workflows'
    expect(page).to have_css('.workflow-section', count: 2)
    expect(page).to have_css('.collapsible-section-toggle.collapsed', text: 'registrationWF')
    expect(page).to have_css('.collapsible-section-toggle.collapsed .text-success', text: 'Complete')
    expect(page).to have_css('.collapsible-section-toggle:not(.collapsed)', text: 'accessionWF')
    expect(page).to have_css('.collapsible-section-toggle:not(.collapsed) .text-danger', text: 'Error')

    within('#accessionwf-collapse.show') do
      expect(page).to have_table(count: 2)
      expect(page).to have_table_caption('accessionwf-2-table', 'accessionWF - Version 2')
      expect(page).to have_table_caption('accessionwf-1-table', 'accessionWF - Version 1')

      row = find_table_row('accessionwf-2-table', 'descriptive-metadata')
      expect(row).to have_css('th', text: 'descriptive-metadata')
      cells = row.all('td')
      expect(cells[0]).to have_text('described')
      expect(cells[1]).to have_text('Skipped')
      expect(cells[2]).to have_text('Note: No descMetadata.xml was provided')
      expect(cells[3]).to have_text('2023-06-21 10:36:19 PT')
      expect(cells[4]).to have_text('less than a minute')
      expect(cells[5]).to have_no_button

      row = find_table_row('accessionwf-2-table', 'sdr-ingest-received')
      cells = row.all('td')
      expect(cells[0]).to have_text('deposited')
      expect(cells[1]).to have_css('.text-danger', text: 'Error')
      expect(cells[2]).to have_css('.text-danger', text: 'Bag validation failed')
      expect(cells[5]).to have_button('Retry')
    end

    # Collapse accessionWF and expand registrationWF.
    click_button 'accessionWF'
    expect(page).to have_no_css('#accessionwf-collapse')
    click_button 'registrationWF'
    within('#registrationwf-collapse.show') do
      expect(page).to have_table(count: 1)
    end

    # Versions tab
    click_button 'Versions'

    within(find_table('versions-table')) do
      expect(page).to have_css('th', text: 'Version')
      expect(page).to have_css('th', text: 'Description')
      expect(page).to have_css('th', text: 'Public version')
      expect(page).to have_css('th', text: 'Registered / opened')
      expect(page).to have_css('th', text: 'Deposited')
      expect(page).to have_css('th', text: 'Download')
      expect(page).to have_css('th', text: 'PURL')
    end

    rows = find_table('versions-table').all('tbody tr')
    cells = rows[0].all('td')
    expect(cells[0]).to have_text('2')
    expect(cells[1]).to have_text('Second version')
    expect(cells[2]).to have_text('2')
    expect(cells[3]).to have_text('2021-03-31 13:23:30 PT')
    expect(cells[4]).to have_text('2021-03-31 14:02:03 PT')
    expect(cells[5]).to have_link('Cocina')
    expect(cells[5]).to have_link('Structural metadata')
    expect(cells[5]).to have_link('Descriptive metadata')
    expect(cells[6]).to have_link('PURL', href: 'https://purl.stanford.edu/bb123cd4567')

    cells = rows[1].all('td')
    expect(cells[0]).to have_text('1')
    expect(cells[1]).to have_text('Initial version')
    expect(cells[2]).to have_text('1')
    expect(cells[3]).to have_text('2020-02-28 12:23:30 PT')
    expect(cells[4]).to have_text('2020-02-28 13:02:03 PT')
    expect(cells[5]).to have_no_link
    expect(cells[6]).to have_link('PURL', href: 'https://purl.stanford.edu/bb123cd4567/version/1')
    expect(cells[2]).to have_button('Withdraw')

    # Events tab
    click_button 'Events'

    within(find_table('events-table')) do
      expect(page).to have_css('th', text: 'When')
      expect(page).to have_css('th', text: 'Event type')
      expect(page).to have_css('th', text: 'Who')
      expect(page).to have_css('th', text: 'Version')
    end

    row = find_table_row('events-table', '2021-03-31 14:01:20 PT')
    expect(row).to have_no_button
    cells = row.all('td')
    expect(cells[1]).to have_text('Publishing complete')
    expect(cells[2]).to have_text('')

    row = find_table_row('events-table', '2021-03-31 13:23:30 PT')
    cells = row.all('td')
    expect(cells[1]).to have_text('Version open')
    expect(cells[2]).to have_text('jdoe')
    expect(cells[3]).to have_text('2')

    # Toggle the event data with the keyboard
    toggle_button = row.find_button('Show details for Version open event')
    expect(page).to have_no_css('#events-table dt', text: 'Description')
    expect(toggle_button['aria-expanded']).to eq('false')
    toggle_button.send_keys(:enter)
    expect(page).to have_css('#events-table tr.toggle-row-data.show dt', text: 'Description')
    expect(toggle_button['aria-expanded']).to eq('true')
    within('#events-table tr.collapse.show') do
      expect(page).to have_css('dd', text: 'Fix title')
      expect(page).to have_css('andypf-json-viewer' \
                               '[aria-label="Request for Version open event at 2021-03-31 13:23:30 PT"]')
    end
    # The event's JSON viewer follows the toggle button in the tab order.
    toggle_button.send_keys(:tab)
    expect(page).to have_css('#events-table andypf-json-viewer:focus')
    toggle_button.send_keys(:space)
    expect(page).to have_no_css('#events-table dt', text: 'Description')
    expect(toggle_button['aria-expanded']).to eq('false')

    # Toggle the event data by clicking the row
    row.find('td', text: 'jdoe').click
    expect(page).to have_css('#events-table tr.toggle-row-data.show dt', text: 'Description')
    expect(toggle_button['aria-expanded']).to eq('true')
    row.find('td', text: 'jdoe').click
    expect(page).to have_no_css('#events-table dt', text: 'Description')
    expect(toggle_button['aria-expanded']).to eq('false')

    # Filter the events
    expect(page).to have_css('form[id^=events_filter_] .ts-count', text: '2 selected')
    find('form[id^=events_filter_] .ts-control').click
    click_button 'Select none'
    expect(page).to have_css('form[id^=events_filter_] .ts-count', text: '0 selected')
    click_button 'Select all'
    expect(page).to have_css('form[id^=events_filter_] .ts-count', text: '52 selected')
    click_button 'Select none'
    # The last event type is listed without searching for it.
    find('.ts-dropdown .option', text: 'Version open').click
    expect(page).to have_css('form[id^=events_filter_] .ts-count', text: '1 selected')
    # A date not in the format fails the browser's check.
    fill_in 'Date from (YYYY-MM-DD)', with: '3/31/2021'
    expect(find_field('Date from (YYYY-MM-DD)').evaluate_script('this.validity.patternMismatch')).to be true
    fill_in 'Date from (YYYY-MM-DD)', with: '2021-03-31'
    # Date to is chosen from the calendar, which opens on the current month.
    within('form[id^=events_filter_] .mtrl-datepicker', text: 'Date to') do
      find('.mtrl-datepicker__trigger').click
      find('.mtrl-datepicker__days:not([inert]) button.mtrl-datepicker__day--today').click
    end
    expect(find_field('Date to (YYYY-MM-DD)')[:'aria-describedby']).not_to include('help')
    to_date = Date.iso8601(find_field('Date to (YYYY-MM-DD)').value)
    click_button 'Filter'

    expect(page).to have_no_css('#events-table td', text: 'Publishing complete')
    expect(page).to have_css('#events-table td', text: 'Version open')
    # The filtered events frame is also reloaded on each page refresh, so may have been requested more than once.
    expect(events_client).to have_received(:list)
      .with(event_types: ['version_open'], from: Time.utc(2021, 3, 31, 7, 0, 0),
            to: to_date.next_day.in_time_zone(Constants::TIME_ZONE)).at_least(:once)

    # Releases tab
    click_button 'Releases'

    expect(page).to have_css('#releases-pane h2', text: 'Releases')
    within(find_table('releases-table')) do
      expect(page).to have_css('td', text: 'Searchworks')
      expect(page).to have_css('td', text: 'PURL sitemap')
      expect(page).to have_css('td', text: '2026-08-01 14:02:03 PT', count: 2)
    end
    # The releases frame is also reloaded on each page refresh, so may have been requested more than once.
    expect(release_tags_client).to have_received(:list).with(public: false).at_least(:once)

    # Files tab
    click_button 'Files'

    expect(page).to have_css('h2', text: 'Files (1)')
    expect(page).to have_css('tbody th', text: 'rr624wq8610_00_0001.jp2')

    # Show the technical metadata with the keyboard, which lazily loads it
    toggle_button = find_button('View technical metadata for rr624wq8610_00_0001.jp2')
    expect(toggle_button['aria-expanded']).to eq('false')
    toggle_button.send_keys(:space)
    within('tbody td .collapse.show turbo-frame') do
      expect(page).to have_css('dt', text: 'Mimetype')
      expect(page).to have_css('dd', text: 'image/jp2')
    end
    expect(toggle_button['aria-expanded']).to eq('true')
    expect(Sdr::TechnicalMetadata).to have_received(:find).with(druid:, filepath: 'rr624wq8610_00_0001.jp2')
    # Enter on the file's row also toggles it.
    find('tbody tr[data-sdr-treegrid-role="file"]', text: 'rr624wq8610_00_0001.jp2').send_keys(:enter)
    expect(page).to have_no_css('tbody td .collapse.show')
    expect(toggle_button['aria-expanded']).to eq('false')
    expect(page).to have_no_css('h2', text: /Resources/)

    # Structure tab
    click_button 'Structure'

    expect(page).to have_css('h2', text: 'Resources (1)')
    within('.file-set-card', text: 'Resource (1): file') do
      expect(page).to have_css('.card-title', text: 'Label: Object 1')
      expect(page).to have_css('td', text: 'rr624wq8610_00_0001.jp2')
    end

    # PURL preview tab
    click_button 'Description preview'
    expect(page).to have_css('p', text: 'preview')
    expect(page).to have_link('View PURL page',
                              href: "https://purl.stanford.edu/#{DruidSupport.bare_druid_from(druid)}", count: 2)

    # Expand the event data, to check that it remains expanded after the page refreshes.
    click_button 'Events'
    click_button 'Show details for Version open event'
    expect(page).to have_css('#events-table tr.toggle-row-data.show dt', text: 'Description')

    # Update the object and look for changes.
    allow(Sdr::Repository).to receive(:find_solr)
      .and_return(build_solr_doc(title: updated_title, last_deposited: nil, license_label: 'CC Zero 1.0'))
    allow(Sdr::Repository).to receive(:find)
      .and_return(build_cocina_object(title: updated_title,
                                      access: {
                                        view: 'world',
                                        download: 'world',
                                        copyright: 'My updated copyright statement',
                                        license: 'https://creativecommons.org/publicdomain/zero/1.0/legalcode',
                                        useAndReproductionStatement: 'My updated use statement'
                                      },
                                      part_label: 'Part 2',
                                      sort_key: nil).new(lock: 'def456'))
    allow(Sdr::WorkflowService).to receive(:workflows_for).and_return([registration_workflow,
                                                                       build_accession_workflow(complete: true)])

    expect(page).to have_css('h1', text: updated_title, wait: 15)
    expect(page).to have_title("#{updated_title} | Argo B3", exact: true)

    click_button 'Events'
    expect(page).to have_css('#events-table tr.toggle-row-data.show dt', text: 'Description')
    expect(find_button('Show details for Version open event')['aria-expanded']).to eq('true')
    # The filter is retained after the page refreshes.
    expect(page).to have_no_css('#events-table td', text: 'Publishing complete')
    expect(page).to have_css('form[id^=events_filter_] .ts-count', text: '1 selected')

    click_button 'Overview'
    expect(find_table('overview-table')).to have_no_css('th', text: 'Last deposited')
    expect(page).to have_table_value('apo-collection-rights-table', 'Access rights', 'View: World, Download: World')
    expect(page).to have_table_value('apo-collection-rights-table', 'License', 'CC Zero 1.0')
    expect(page).to have_table_value('serials-table', 'Part label', 'Part 2')
    expect(find_table('serials-table')).to have_no_css('th', text: 'Sort key')
    within('.card', text: 'Use and reproduction') do
      expect(page).to have_css('.card-text', text: 'My updated use statement')
    end
    within('.card', text: 'Copyright') do
      expect(page).to have_css('.card-text', text: 'My updated copyright statement')
    end

    click_button 'Cocina JSON'
    expect_cocina_json_title(updated_title)

    click_button 'Workflows'
    expect(page).to have_css('.workflow-section', count: 2)
    expect(page).to have_css('.collapsible-section-toggle:not(.collapsed)', text: 'registrationWF')
    expect(page).to have_css('.collapsible-section-toggle:not(.collapsed) .text-success', text: 'Complete')
    expect(page).to have_css('.collapsible-section-toggle.collapsed', text: 'accessionWF')
    expect(page).to have_css('.collapsible-section-toggle.collapsed .text-success', text: 'Complete')

    click_button 'accessionWF'

    within('#accessionwf-collapse.show') do
      row = find_table_row('accessionwf-2-table', 'sdr-ingest-received')
      cells = row.all('td')
      expect(cells[1]).to have_text('Completed')
      expect(page).to have_no_css('td .text-danger', text: 'Bag validation failed')
      expect(cells[5]).to have_no_button
    end

    # Pinning and unpinning the object, beside a heading of only the title
    expect(page).to have_css('h1', exact_text: updated_title)
    within('.object-heading') do
      expect(page).to have_css('.bi-pin')
      expect(page).to have_no_css('.bi-pin-fill')
      expect(page).to have_button('Pin')

      click_button 'Pin'
    end

    expect(page).to have_toast('Pin added')
    within('.object-heading') do
      expect(page).to have_css('.bi-pin-fill')
      expect(page).to have_no_css('.bi-pin')
      expect(page).to have_button('Unpin')

      click_button 'Unpin'
    end

    expect(page).to have_toast('Pin removed')
    within('.object-heading') do
      expect(page).to have_css('.bi-pin')
      expect(page).to have_no_css('.bi-pin-fill')
    end

    # Pinning and unpinning a tag
    within('.card', text: 'Tags') do
      within('li', text: 'Ticket : TESTREQ-1') do
        expect(page).to have_css('.bi-pin')
        expect(page).to have_no_css('.bi-pin-fill')

        find('.bi-pin').click
      end
    end

    expect(page).to have_toast('Pin added')
    within('.card', text: 'Tags') do
      within('li', text: 'Ticket : TESTREQ-1') do
        expect(page).to have_css('.bi-pin-fill')
        expect(page).to have_no_css('.bi-pin')
      end
    end

    # Republishing the object
    click_button 'Republish'

    expect(page).to have_toast('Republishing started')
    expect(Sdr::Repository).to have_received(:publish).with(druid:, lane_id: 'low')
  end

  context 'when arriving from a search result with a search_position' do
    let(:previous_druid) { 'druid:pp111qq2222' }
    let(:next_druid) { 'druid:nn333rr4444' }

    before do
      allow(Sdr::Repository).to receive_messages(find_solr: build_solr_doc(title: original_title),
                                                 find: build_cocina_object(title: original_title))
      allow(Sdr::WorkflowService).to receive(:workflows_for).and_return([])
      # The dashboard, visited to set the last search cookie, searches for recent drafts and deposits.
      allow(Searchers::Item).to receive(:call).and_return([])
      # It also looks up recent objects, which a session left from an earlier example may hold.
      allow(Searchers::ItemByDruid).to receive(:call).and_return([])
      allow(Search::SolrService).to receive(:post)
        .with(request: hash_including(start: 1, rows: 3))
        .and_return('response' => { 'numFound' => 10,
                                    'docs' => [{ 'id' => previous_druid }, { 'id' => druid }, { 'id' => next_druid }] })
    end

    it 'redirects through /track to a clean URL and renders previous/next links' do
      visit "/objects/#{druid}/track?search_position=3"

      expect(page).to have_current_path("/objects/#{druid}")
      expect(page).to have_css('.item-search-navigation', text: /3\s+of\s+10/)
      expect(page).to have_link('« Previous', href: "/objects/#{previous_druid}/track?search_position=2")
      expect(page).to have_link('Next »', href: "/objects/#{next_druid}/track?search_position=4")
      expect(Search::SolrService).to have_received(:post).once
    end

    it 'remembers the position for a later visit to the same object with a clean URL' do
      visit "/objects/#{druid}/track?search_position=3"
      expect(page).to have_current_path("/objects/#{druid}")

      visit "/objects/#{druid}"

      expect(page).to have_css('.item-search-navigation', text: /3\s+of\s+10/)
      expect(page).to have_link('« Previous', href: "/objects/#{previous_druid}/track?search_position=2")
    end

    it 'keeps the search results link but not item navigation when the item no longer matches the search' do
      allow(Search::SolrService).to receive(:post)
        .with(request: hash_including(start: 1, rows: 3))
        .and_return('response' => { 'numFound' => 0, 'docs' => [] })

      visit "/objects/#{druid}/track?search_position=3"

      expect(page).to have_css('h1', text: original_title)
      expect(page).to have_link('← Search results')
      expect(page).to have_no_css('.item-search-navigation')
    end

    it 'does not render item navigation for an invalid position' do
      visit "/objects/#{druid}/track?search_position=-1"

      expect(page).to have_css('h1', text: original_title)
      expect(page).to have_no_css('.item-search-navigation')
      expect(Search::SolrService).not_to have_received(:post)
    end

    it 'does not use a position remembered for a different object' do
      set_last_search_cookie(search_position: 3, search_position_druid: 'druid:zz999zz9999')

      visit "/objects/#{druid}"

      expect(page).to have_css('h1', text: original_title)
      expect(page).to have_no_css('.item-search-navigation')
      expect(Search::SolrService).not_to have_received(:post)
    end

    context 'without a saved search' do
      before do
        page.driver.browser.manage.delete_cookie(:last_search)
      end

      it 'does not render search navigation' do
        visit "/objects/#{druid}/track?search_position=3"

        expect(page).to have_current_path("/objects/#{druid}")
        expect(page).to have_css('h1', text: original_title)
        expect(page).to have_no_link('← Search results')
        expect(page).to have_no_css('.item-search-navigation')
        expect(Search::SolrService).not_to have_received(:post)
      end

      it 'does not error when visiting without a search_position param' do
        visit "/objects/#{druid}"

        expect(page).to have_css('h1', text: original_title)
        expect(page).to have_no_css('.item-search-navigation')
      end
    end
  end

  context 'when the object is a virtual object' do
    let(:first_constituent_druid) { 'druid:jh330cm3013' }
    let(:second_constituent_druid) { 'druid:mn667qr8901' }

    let(:virtual_object_solr_doc) do
      {
        Search::Fields::ID => druid,
        Search::Fields::OBJECT_TYPES => ['virtual object'],
        Search::Fields::TITLE => original_title,
        Search::Fields::APO_DRUID => [apo_druid],
        Search::Fields::APO_TITLE => ['My APO'],
        Search::Fields::CONTENT_TYPES => ['book'],
        Search::Fields::ALL_TAGS => []
      }
    end

    let(:virtual_object_cocina_object) do
      build(:dro_with_metadata, id: druid, admin_policy_id: apo_druid)
        .new(
          structural: {
            hasMemberOrders: [{ members: [first_constituent_druid, second_constituent_druid] }]
          },
          description: {
            title: [{ value: original_title }],
            purl: 'https://purl.stanford.edu/bb123cd4567'
          }
        )
    end

    before do
      allow(Sdr::Repository).to receive_messages(find_solr: virtual_object_solr_doc,
                                                 find: virtual_object_cocina_object)
      allow(Sdr::WorkflowService).to receive(:workflows_for).and_return([])
      allow(Searchers::ItemByDruid).to receive(:call).and_return(
        [
          SearchResults::Item.new(solr_doc: { Search::Fields::ID => first_constituent_druid,
                                              Search::Fields::TITLE => 'Constituent one' }),
          SearchResults::Item.new(solr_doc: { Search::Fields::ID => second_constituent_druid,
                                              Search::Fields::TITLE => 'Constituent two' })
        ]
      )
    end

    it 'shows the Constituents tab, listing the constituent items' do
      visit "/objects/#{druid}"

      expect(page).to have_css('.object-show.object-type-virtual-object .object-type-badge', text: 'VIRTUAL OBJECT')
      click_button 'Constituents'

      expect(page).to have_css('h2', text: 'Items in this virtual object (2)')
      expect(page).to have_link('Constituent one', href: "/objects/#{first_constituent_druid}")
      expect(page).to have_link('Constituent two', href: "/objects/#{second_constituent_druid}")
      expect(page).to have_css('td', text: 'jh330cm3013')
      expect(page).to have_css('td', text: 'mn667qr8901')
    end
  end

  describe 'depositing a draft from the status box' do
    let(:version_status) do
      instance_double(Dor::Services::Client::ObjectVersion::VersionStatus, assembling?: false, accessioning?: false,
                                                                           closed?: false, version: 2, open?: true,
                                                                           openable?: false, closeable?: true,
                                                                           discardable?: true,
                                                                           version_description: 'Fixed the abstract')
    end

    before do
      create(:permission, :edit, workgroup: 'sdr:argo-access', target_druid: druid)
      allow(Sdr::Repository).to receive_messages(find_solr: build_solr_doc(title: original_title),
                                                 find: build_cocina_object(title: original_title))
      allow(Sdr::DepositDraftService).to receive(:call)
    end

    it 'cancels without changing anything, then describes the version, chooses recipients, and deposits' do
      recipient = create(:user, name: 'Jane Stanford', email_address: 'jlstan@stanford.edu')
      visit "/objects/#{druid}"

      click_button 'Deposit'
      expect(page).to have_field('Version description', with: 'Fixed the abstract')
      fill_in 'Version description', with: 'Changed my mind'
      choose_recipient('Jane')
      click_button 'Cancel'
      expect(page).to have_no_field('Version description')

      click_button 'Deposit'
      expect(page).to have_field('Version description', with: 'Fixed the abstract')
      expect(find_multi_select_items(from: 'Additional recipients', count: 0)).to be_empty
      fill_in 'Version description', with: 'Fixed the title'
      choose_recipient('jlst')
      within('.dropdown-menu') { click_button 'Deposit' }

      expect(page).to have_toast('Deposit started.')
      expect(page).to have_no_field('Version description')
      expect(Sdr::DepositDraftService).to have_received(:call)
        .with(hash_including(version_description: 'Fixed the title')).once
      expect(TrackedDeposit.sole.recipients).to eq([recipient])
    end

    def choose_recipient(query)
      find_multi_select('Additional recipients').find('.ts-control input').send_keys(query)
      find('.ts-dropdown .option', text: 'Jane Stanford (jlstan)').click
      expect(find_multi_select_items(from: 'Additional recipients', count: 1).sole).to have_text('Jane Stanford')
    end
  end

  describe 'retrying a process in error' do
    let(:process_client) { instance_double(Dor::Services::Client::Process) }
    let(:workflow_client) { instance_double(Dor::Services::Client::ObjectWorkflow, process: process_client) }

    before do
      create(:permission, :edit, workgroup: 'sdr:argo-access', target_druid: druid)
      allow(Sdr::Repository).to receive_messages(find_solr: build_solr_doc(title: original_title),
                                                 find: build_cocina_object(title: original_title))
      allow(object_client).to receive(:workflow).with('accessionWF').and_return(workflow_client)
      retried = false
      allow(process_client).to receive(:update) { retried = true }
      allow(Sdr::WorkflowService).to receive(:workflows_for) do
        [registration_workflow, build_accession_workflow(complete: retried)]
      end
    end

    it 'retries the process and reloads only the workflows' do
      allow(TrackedDeposit).to receive(:process_retried!).and_call_original
      visit "/objects/#{druid}"
      click_button 'Workflows'
      expect(page).to have_css('.collapsible-section-toggle', text: /accessionWF\s+Error/)

      within(find_table_row('accessionwf-2-table', 'sdr-ingest-received')) { click_button 'Retry' }

      expect(page).to have_toast('Retrying process.')
      expect(page).to have_css('.collapsible-section-toggle', text: /accessionWF\s+Complete/)
      expect(process_client).to have_received(:update)
        .with(status: 'waiting', note: nil, version: '2', current_status: 'error')
      expect(TrackedDeposit).to have_received(:process_retried!).with(druid:)
      # The page itself was not refreshed.
      expect(object_client).to have_received(:lock).once
    end
  end
end
