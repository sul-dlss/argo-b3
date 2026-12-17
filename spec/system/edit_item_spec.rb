# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Edit an item' do
  include_context 'with show page object client'

  let(:druid) { 'druid:bc123df4567' }
  let(:cocina_object) { build(:dro_with_metadata, id: druid, source_id: 'sul:original') }
  let(:apo_druid) { cocina_object.administrative.hasAdminPolicy }
  let(:opened_cocina_object) { cocina_object.new(version: 2, lock: 'opened-lock') }
  let!(:user) { create(:user) }
  let(:world_cocina_object) { cocina_object.new(access: { view: 'world', download: 'world' }) }

  # The version is closed, so editing opens a new version.
  let(:version_status) do
    Dor::Services::Client::ObjectVersion::VersionStatus.new(versionId: 1, open: false, openable: true,
                                                            closeable: false, assembling: false,
                                                            accessioning: false, discardable: false,
                                                            versionDescription: 'Initial version')
  end

  before do
    create(:permission, :read_unrestricted, workgroup: user.groups.first)
    create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)

    sign_in(user)

    allow(Sdr::Repository).to receive_messages(find: cocina_object, find_solr: build(:solr_item, druid:),
                                               source_id_exists?: false, accession: nil)
    allow(Sdr::Repository).to receive(:update) { |cocina_object:, **| cocina_object.new(lock: 'updated-lock') }
    allow(version_client).to receive(:open).and_return(opened_cocina_object)
    allow(Searchers::AdminPolicyList).to receive(:call).and_return([])
    allow(Searchers::TitlesByDruid).to receive(:call) do |druids:|
      druids.index_with { |druid| DruidSupport.bare_druid_from(druid) }
    end
    allow(Sdr::WorkflowService).to receive(:workflows_for).and_return([])
  end

  it 'edits the item and deposits' do
    visit object_path(druid)
    click_link 'Edit item'

    expect(page).to have_current_path(edit_item_path(druid))
    expect(page).to have_css('#description-tab.active')
    expect(page).to have_no_button('Previous')
    expect(page).to have_button('Save as draft')
    expect(page).to have_css('#deposit-tab', text: 'Deposit')
    expect(page).to have_no_button('Deposit', type: 'submit')

    fill_in 'Source ID', with: 'sul:changed'

    click_button 'APO, collection, rights'
    expect(page).to have_css('#rights-tab.active')
    # The user cannot otherwise select the item's APO, so it is labeled with its druid.
    expect(find_searchable_select('APO'))
      .to have_css('.ts-control .item', exact_text: DruidSupport.bare_druid_from(apo_druid))
    expect(page).to have_field('Without embargo', type: 'radio', checked: true, visible: :all)
    expect(page).to have_select('item[embargo_view]', disabled: true, visible: :all)
    fill_in 'Copyright', with: 'Copyright © Stanford University.'
    select 'CC Zero 1.0', from: 'License'

    # The tab and the submit button are both labeled "Deposit".
    find_by_id('deposit-tab').click
    expect(page).to have_css('#deposit-tab.active')
    # The version is closed, so there is no version description to prefill.
    expect(page).to have_field('Version description', with: '')
    fill_in 'Version description', with: 'Changed the source ID'

    click_button 'Deposit', type: 'submit'

    expect(page).to have_current_path(object_path(druid))
    expect(page).to have_toast('Item updated and deposit started.')

    expect(version_client).to have_received(:open)
      .with(description: 'Changed the source ID', opening_user_name: user.sunetid)
    expect(Sdr::Repository).to have_received(:update)
      .with(cocina_object: having_attributes(
        version: 2, lock: 'opened-lock',
        identification: having_attributes(sourceId: 'sul:changed'),
        administrative: having_attributes(hasAdminPolicy: apo_druid),
        access: having_attributes(copyright: 'Copyright © Stanford University.',
                                  license: 'https://creativecommons.org/publicdomain/zero/1.0/legalcode')
      ),
            user_name: user.sunetid, description: nil)
    expect(Sdr::Repository).to have_received(:accession)
      .with(cocina_object: having_attributes(lock: 'updated-lock'), user_name: user.sunetid, context: {})
  end

  it 'flags a blank Source ID on the Description tab' do
    visit edit_item_path(druid)

    fill_in 'Source ID', with: ''
    find_by_id('deposit-tab').click
    fill_in 'Version description', with: 'Removed the source ID'
    click_button 'Deposit', type: 'submit'

    expect(page).to have_css('#description-tab.active.is-invalid')
    expect(page).to have_css('#item_source_id.is-invalid')
    expect(Sdr::Repository).not_to have_received(:update)
  end

  it 'edits the item and redirects to edit files' do
    visit edit_item_path(druid)

    fill_in 'Source ID', with: 'sul:changed'

    find_by_id('deposit-tab').click
    fill_in 'Version description', with: 'Changed the source ID'
    click_button 'Save draft and edit files'

    expect(page).to have_current_path(edit_content_path(druid))
    expect(page).to have_toast('Item updated.')

    expect(Sdr::Repository).to have_received(:update)
      .with(cocina_object: having_attributes(identification: having_attributes(sourceId: 'sul:changed')),
            user_name: user.sunetid, description: nil)
    expect(Sdr::Repository).not_to have_received(:accession)
  end

  it 'edits the description with the field editor and saves a draft' do
    visit edit_item_path(druid)

    expect(page).to have_field('Edit fields', type: 'radio', checked: true, visible: :all)
    find('input[name^="item[description_fields][title]"][name$="[value]"]').fill_in(with: 'An edited title')
    click_button '+ Add note'
    find('select[name^="item[description_fields][note]"][name$="[type]"]').select('Abstract')
    find('textarea[name^="item[description_fields][note]"][name$="[value]"]').fill_in(with: 'An added abstract.')

    find_by_id('deposit-tab').click
    fill_in 'Version description', with: 'Edited the description'
    click_button 'Save as draft'

    expect(page).to have_current_path(object_path(druid))
    expect(page).to have_toast('Item updated.')
    expect(Sdr::Repository).to have_received(:update)
      .with(cocina_object: having_attributes(description: having_attributes(
        title: [having_attributes(value: 'An edited title')],
        note: [having_attributes(value: 'An added abstract.', type: 'abstract')]
      )), user_name: user.sunetid, description: nil)
  end

  context 'when the description mixes entry shapes and has fields the editor does not show' do
    let(:cocina_object) do
      build(:dro_with_metadata, id: druid, source_id: 'sul:original').then do |dro|
        dro.new(description: dro.description.to_h.merge(
          title: [{ structuredValue: [{ value: 'Birds', type: 'main title' }] },
                  { value: 'Birds of America', type: 'alternative' }],
          subject: [{ value: 'Birds', type: 'topic' },
                    { structuredValue: [{ value: 'Birds', type: 'topic' }, { value: 'Ohio', type: 'place' }] }],
          language: [{ code: 'eng', value: 'English', source: { code: 'iso639-2b' } }]
        ))
      end
    end

    it 'saves every entry, keeping the fields the editor does not show' do
      visit edit_item_path(druid)

      fill_in 'Source ID', with: 'sul:changed'
      find_by_id('deposit-tab').click
      fill_in 'Version description', with: 'Changed the source ID'
      click_button 'Save as draft'

      expect(page).to have_toast('Item updated.')
      expect(Sdr::Repository).to have_received(:update) do |cocina_object:, **|
        description = cocina_object.description
        expect(description.title.map(&:value)).to eq([nil, 'Birds of America'])
        expect(description.title.first.structuredValue.map(&:value)).to eq(['Birds'])
        expect(description.subject.map(&:value)).to eq(['Birds', nil])
        expect(description.language.first.source.code).to eq('iso639-2b')
      end
    end
  end

  it 'makes the files dark when the item is made dark, even when not overwriting file-level rights' do
    allow(Sdr::Repository).to receive(:find).and_return(world_cocina_object)
    allow(version_client).to receive(:open).and_return(world_cocina_object.new(version: 2, lock: 'opened-lock'))
    content = create(:content, :mutable, druid:, lock: world_cocina_object.lock)
    content_file = create(:content_file, content_file_set: create(:content_file_set, content:))

    visit edit_item_path(druid)

    click_button 'APO, collection, rights'
    uncheck 'Overwrite file-level rights'
    select 'Dark', from: 'View access'
    expect(page).to have_field('Overwrite file-level rights', checked: true, disabled: true)

    find_by_id('deposit-tab').click
    fill_in 'Version description', with: 'Made dark'
    click_button 'Save as draft', match: :first

    expect(page).to have_toast('Item updated.')
    expect(Sdr::Repository).to have_received(:update)
      .with(cocina_object: having_attributes(access: having_attributes(view: 'dark', download: 'none')),
            user_name: user.sunetid, description: nil)
    expect(content_file.reload).to have_attributes(view: 'dark', download: 'none', shelve: false, publish: false)
  end

  it 'asks whether to keep the previous version public unless the item is made dark' do
    allow(Sdr::Repository).to receive(:find).and_return(world_cocina_object)
    allow(version_client).to receive(:open).and_return(world_cocina_object.new(version: 2, lock: 'opened-lock'))
    legend = 'Do you want to keep the previous version accessible as a public version?'

    visit edit_item_path(druid)

    find_by_id('deposit-tab').click
    within('fieldset', text: legend) do
      expect(page).to have_field('No', type: 'radio', checked: true)
    end

    click_button 'APO, collection, rights'
    select 'Dark', from: 'View access'
    find_by_id('deposit-tab').click
    expect(page).to have_no_css('legend', text: legend)

    click_button 'APO, collection, rights'
    select 'World', from: 'View access'
    find_by_id('deposit-tab').click
    within('fieldset', text: legend) { choose 'Yes' }
    fill_in 'Version description', with: 'Corrected the title'
    click_button 'Deposit', type: 'submit'

    expect(page).to have_toast('Item updated and deposit started.')
    expect(Sdr::Repository).to have_received(:accession).with(hash_including(context: { userVersions: 'new' }))
  end

  it 'deposits without a new user version when the item is made dark after choosing to keep the previous version' do
    allow(Sdr::Repository).to receive(:find).and_return(world_cocina_object)
    allow(version_client).to receive(:open).and_return(world_cocina_object.new(version: 2, lock: 'opened-lock'))

    visit edit_item_path(druid)

    find_by_id('deposit-tab').click
    within('fieldset', text: 'Do you want to keep the previous version accessible as a public version?') do
      choose 'Yes'
    end
    click_button 'APO, collection, rights'
    select 'Dark', from: 'View access'
    find_by_id('deposit-tab').click
    fill_in 'Version description', with: 'Made dark'
    click_button 'Deposit', type: 'submit'

    expect(page).to have_toast('Item updated and deposit started.')
    expect(Sdr::Repository).to have_received(:accession).with(hash_including(context: {}))
  end

  context 'when the item has Folio catalog links' do
    let(:cocina_object) do
      build(:dro_with_metadata, id: druid, source_id: 'sul:original').then do |dro|
        dro.new(identification: dro.identification.to_h.merge(
          catalogLinks: [{ catalog: 'folio', catalogRecordId: 'in111', refresh: true },
                         { catalog: 'folio', catalogRecordId: 'in222', refresh: false }]
        ))
      end
    end

    before do
      allow(CatalogRepository).to receive_messages(exists?: true, title: 'Pride and prejudice')
    end

    it 'previews the FOLIO record for an additional FOLIO Instance HRID' do
      visit edit_item_path(druid)

      click_button 'Description'
      within(:fieldset, 'Additional FOLIO Instance HRIDs') do
        click_button 'Preview FOLIO record'

        expect(page).to have_text('FOLIO title statement: Pride and prejudice')
      end
      expect(CatalogRepository).to have_received(:title).with(catalog_record_id: 'in222')
    end

    it 'hides uploading a description spreadsheet while refreshing on deposit' do
      visit edit_item_path(druid)

      click_button 'Description'
      expect(page).to have_field('Refresh on deposit', checked: true)
      expect(page).to have_field('Upload description spreadsheet', type: 'file', disabled: true, visible: :hidden)

      uncheck 'Refresh on deposit'
      # The description is edited with the field editor unless uploading a spreadsheet is chosen.
      expect(page).to have_field('Upload description spreadsheet', type: 'file', disabled: true, visible: :hidden)
      find('label', text: 'Upload spreadsheet').click
      expect(page).to have_field('Upload description spreadsheet', type: 'file', disabled: false)

      check 'Refresh on deposit'
      expect(page).to have_field('Upload description spreadsheet', type: 'file', disabled: true, visible: :hidden)
    end

    it 'replaces the additional FOLIO Instance HRIDs' do
      visit edit_item_path(druid)

      click_button 'Description'
      expect(page).to have_field('FOLIO Instance HRID', with: 'in111')
      within(:fieldset, 'Additional FOLIO Instance HRIDs') do
        expect(page).to have_field('Additional FOLIO Instance HRID', with: 'in222')
        click_button 'Remove'
        # Removing the last row leaves a blank row.
        fill_in 'Additional FOLIO Instance HRID', with: 'in333'
        click_button 'Add another FOLIO Instance HRID'
        all('input[type="text"]').last.fill_in(with: 'in444')
      end

      find_by_id('deposit-tab').click
      fill_in 'Version description', with: 'Changed the HRIDs'
      click_button 'Save as draft', match: :first

      expect(page).to have_toast('Item updated.')
      expect(CatalogRepository).to have_received(:exists?).twice
      expect(Sdr::Repository).to have_received(:update) do |cocina_object:, **|
        expect(cocina_object.identification.catalogLinks.map(&:to_h)).to contain_exactly(
          { catalog: 'folio', catalogRecordId: 'in111', refresh: true },
          { catalog: 'folio', catalogRecordId: 'in333', refresh: false },
          { catalog: 'folio', catalogRecordId: 'in444', refresh: false },
          { catalog: 'previous folio', catalogRecordId: 'in222', refresh: false }
        )
      end
    end
  end

  context 'when the item is in a collection' do
    let(:collection_druid) { 'druid:cd234fg5678' }
    let(:cocina_object) do
      build(:dro_with_metadata, id: druid).new(structural: { isMemberOf: [collection_druid] })
    end

    before do
      allow(Searchers::TitlesByDruid).to receive(:call).and_return(collection_druid => 'Art History Slides')
    end

    it 'removes the item from all collections' do
      visit edit_item_path(druid)

      click_button 'APO, collection, rights'
      within('.ts-control .item', text: 'Art History Slides') { find('.remove').click }
      expect(page).to have_no_css('.ts-control .item', text: 'Art History Slides')

      find_by_id('deposit-tab').click
      fill_in 'Version description', with: 'Removed the collection'
      click_button 'Save as draft', match: :first

      expect(page).to have_toast('Item updated.')
      expect(Sdr::Repository).to have_received(:update)
        .with(cocina_object: having_attributes(structural: having_attributes(isMemberOf: [])),
              user_name: user.sunetid, description: nil)
    end
  end

  context 'when discarding the draft' do
    let(:cocina_object) { build(:dro_with_metadata, id: druid, version: 2) }
    let(:version_status) do
      Dor::Services::Client::ObjectVersion::VersionStatus.new(versionId: 2, open: true, openable: false,
                                                              closeable: true, assembling: false,
                                                              accessioning: false, discardable: true,
                                                              versionDescription: 'Changed the title')
    end
    let!(:content) { create(:content, :mutable, druid:, lock: cocina_object.lock) }

    before do
      allow(version_client).to receive(:discard)
    end

    it 'confirms, discards the version and the mutable content, and returns to the object page' do
      visit edit_item_path(druid)

      click_and_accept_confirm(/\ADiscard this draft\?/, find_link('Discard draft'))

      expect(page).to have_current_path(object_path(druid))
      expect(page).to have_toast('Draft discarded.')
      expect(version_client).to have_received(:discard)
      expect(Content.exists?(content.id)).to be false
    end
  end
end
