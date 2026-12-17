# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Create an item' do
  let(:workgroup) { 'sdr:test-workgroup' }
  let!(:user) { create(:user, groups: [workgroup]) }

  let(:apo_druid) { generate(:unique_druid) }
  let(:apo_title) { 'My APO' }

  before do
    sign_in user

    create(:permission, :edit, workgroup:, target_druid: apo_druid)

    allow(Searchers::AdminPolicyList).to receive(:call).and_return([[apo_title, apo_druid]])
    # For applying the APO defaults when the APO is selected.
    allow(Sdr::Repository).to receive(:find).and_return(build(:admin_policy_with_metadata, id: apo_druid))
    # A blank query (on focus) returns fewer collections, so that the typed query's results can be awaited.
    allow(Searchers::CollectionList).to receive(:call) do |query:, **|
      collections = [['Art History Slides', 'druid:bc123df4567'], ['Art Maps', 'druid:gh456jk7890']]
      query.blank? ? collections.last(1) : collections
    end
    allow(Searchers::TagSuggestions).to receive(:call).and_return([])
  end

  context 'when valid' do
    include_context 'with show page object client'

    let(:registered_cocina_object) { build(:dro_with_metadata, admin_policy_id: apo_druid) }
    let(:druid) { registered_cocina_object.externalIdentifier }

    before do
      allow(Sdr::Repository).to receive_messages(accession: nil, create_release_tag: nil,
                                                 register: registered_cocina_object, find: registered_cocina_object,
                                                 find_solr: build(:solr_item, druid:, title: 'The Title', apo_druid:),
                                                 lock: registered_cocina_object.lock,
                                                 source_id_exists?: false)
      allow(Sdr::WorkflowService).to receive(:workflows_for).and_return([])
    end

    it 'registers a valid cocina object' do
      visit new_item_path

      expect(page).to have_link('Cancel', href: root_path)
      expect(page).to have_button('Next')
      expect(page).to have_no_button('Previous')

      fill_in 'Source ID', with: 'new:source-id'
      select 'image', from: 'Content type'

      click_button 'Next'
      expect(page).to have_css('#description-tab.active')

      click_button 'Previous'
      expect(page).to have_css('#details-tab.active')
      click_button 'Next'
      expect(page).to have_css('#description-tab.active')

      # 'Enter title myself' is selected by default.
      fill_in 'Title', with: 'The Title'

      click_button 'Next'
      expect(page).to have_css('#rights-tab.active')
      select_searchable_option(apo_title, from: 'APO')

      check 'Only view collections in selected APO'
      collection_input = find_field(placeholder: 'Start typing the collection name or druid...')
      # The first collections are shown on focus, before typing.
      collection_input.click
      expect(page).to have_css('.ts-dropdown .option', text: 'Art Maps')
      expect(Searchers::CollectionList).to have_received(:call)
        .with(query: '', user_scope: an_instance_of(Permissions::UserScope), apo_druid:)
      collection_input.fill_in(with: 'Art')
      find('.ts-dropdown .option', text: 'Art History Slides').click
      # The input is cleared after selecting.
      expect(collection_input.value).to be_empty
      collection_input.fill_in(with: 'Art')
      find('.ts-dropdown .option', text: 'Art Maps').click
      expect(page).to have_css('.ts-control .item', text: 'Art History Slides')
      expect(page).to have_css('.ts-control .item', text: 'Art Maps')
      expect(Searchers::CollectionList).to have_received(:call)
        .with(query: 'Art', user_scope: an_instance_of(Permissions::UserScope), apo_druid:).at_least(:once)

      # Only the section for the selected access settings toggle option is shown. The other
      # section is disabled so that its fields are not submitted.
      expect(page).to have_no_css('legend', text: 'Access settings during embargo')
      expect(page).to have_select('item[access_view]', disabled: false)
      expect(page).to have_select('item[embargo_view]', disabled: true, visible: :all)

      choose 'With embargo', allow_label_click: true
      expect(page).to have_css('legend', text: 'Access settings during embargo')
      expect(page).to have_select('item[embargo_view]', disabled: false)
      expect(page).to have_select('item[access_view]', disabled: false)

      choose 'Without embargo', allow_label_click: true
      expect(page).to have_no_css('legend', text: 'Access settings during embargo')
      expect(page).to have_select('item[embargo_view]', disabled: true, visible: :all)

      # No license is selected by default.
      expect(page).to have_select('License', selected: '')

      fill_in 'Use and reproduction', with: 'Property rights reside with the repository.'
      fill_in 'Copyright', with: 'Copyright © Stanford University.'
      select 'CC Zero 1.0', from: 'License'

      click_button 'Next'
      expect(page).to have_css('#tags-tab.active')
      fill_in_tag 'item[other_tags_attributes][0][tag]', with: 'Registered By : mjgiarlo'
      click_button 'Add another tag'
      fill_in_tag 'item[other_tags_attributes][1][tag]', with: 'Remediated By : 5.0.0'
      fill_in_tag 'item[project_tags_attributes][0][tag]', with: 'Argo'
      click_button 'Add another project'
      fill_in_tag 'item[project_tags_attributes][1][tag]', with: 'Google Books'
      fill_in_tag 'item[ticket_tags_attributes][0][tag]', with: 'ABC-123'
      click_button 'Add another ticket'
      fill_in_tag 'item[ticket_tags_attributes][1][tag]', with: 'ABC-456'

      click_button 'Next'
      expect(page).to have_css('#release-tab.active')
      select 'Release', from: 'SearchWorks'
      select 'Do not release', from: 'EarthWorks'

      click_button 'Next'
      expect(page).to have_css('#deposit-tab.active')
      expect(page).to have_button('Previous')
      expect(page).to have_no_button('Next')

      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")
      expect(page).to have_toast('Item registered.')

      expect(Sdr::Repository).to have_received(:register) do |args|
        request_cocina_object = args[:request_cocina_object]
        expect(request_cocina_object).to be_a(Cocina::Models::RequestDRO)
        expect(request_cocina_object.type).to eq(Cocina::Models::ObjectType.image)
        expect(request_cocina_object.identification.sourceId).to eq('new:source-id')
        expect(request_cocina_object.administrative.hasAdminPolicy).to eq(apo_druid)
        expect(request_cocina_object.structural.isMemberOf).to eq(%w[druid:bc123df4567 druid:gh456jk7890])
        expect(request_cocina_object.description.title.first.value).to eq('The Title')
        expect(request_cocina_object.access.view).to eq('world')
        expect(request_cocina_object.access.download).to eq('world')
        expect(request_cocina_object.access.useAndReproductionStatement)
          .to eq('Property rights reside with the repository.')
        expect(request_cocina_object.access.copyright).to eq('Copyright © Stanford University.')
        expect(request_cocina_object.access.license)
          .to eq('https://creativecommons.org/publicdomain/zero/1.0/legalcode')

        expect(args[:user_name]).to eq(user.sunetid)
        expect(args[:tags]).to eq(['Registered By : mjgiarlo', 'Remediated By : 5.0.0',
                                   'Project : Argo', 'Project : Google Books',
                                   'Ticket : ABC-123', 'Ticket : ABC-456'])
      end

      expect(Sdr::Repository).not_to have_received(:accession)

      expect(Sdr::Repository).to have_received(:create_release_tag)
        .with(druid:, user_name: user.sunetid, release_target: 'Searchworks', release: true)
      expect(Sdr::Repository).to have_received(:create_release_tag)
        .with(druid:, user_name: user.sunetid, release_target: 'Earthworks', release: false)
      expect(Sdr::Repository).not_to have_received(:create_release_tag)
        .with(druid:, user_name: user.sunetid, release_target: 'PURL sitemap', release: true)
    end

    it 'registers a valid cocina object without a license or rights statements' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')
      # Leaving Use and reproduction, Copyright, and License blank.

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")

      expect(Sdr::Repository).to have_received(:register) do |args|
        access = args[:request_cocina_object].access
        expect(access.useAndReproductionStatement).to be_nil
        expect(access.copyright).to be_nil
        expect(access.license).to be_nil
      end
    end

    it 'registers a valid cocina object with a generated source id' do
      allow(SecureRandom).to receive(:uuid).and_return('11111111-1111-1111-1111-111111111111')

      visit new_item_path

      choose 'Enter prefix to autogenerate source ID'
      fill_in 'Source ID prefix', with: 'new'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")
      expect(page).to have_toast('Item registered.')

      expect(Sdr::Repository).to have_received(:register) do |args|
        request_cocina_object = args[:request_cocina_object]
        expect(request_cocina_object.identification.sourceId).to eq('new:11111111-1111-1111-1111-111111111111')
      end
    end

    it 'registers a valid cocina object with a FOLIO Instance HRID instead of a title' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      choose 'Retrieve description from FOLIO'
      fill_in 'FOLIO Instance HRID', with: 'in11403803'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")
      expect(page).to have_toast('Item registered.')

      expect(Sdr::Repository).to have_received(:register) do |args|
        catalog_link = args[:request_cocina_object].identification.catalogLinks.first
        expect(catalog_link.catalog).to eq('folio')
        expect(catalog_link.catalogRecordId).to eq('in11403803')
        expect(catalog_link.refresh).to be(true)
      end
    end

    it 'registers a valid cocina object with a description from a spreadsheet' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      choose 'Upload description spreadsheet'
      attach_file 'Upload a CSV file', file_fixture('item_description.csv')

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")
      expect(page).to have_toast('Item registered.')

      expect(Sdr::Repository).to have_received(:register) do |args|
        description = args[:request_cocina_object].description
        expect(description.title.first.value).to eq('A spreadsheet title')
        expect(description.note.first.value).to eq('A note')
      end
    end

    it 'registers a valid cocina object with Stanford access' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')
      select 'Stanford', from: 'View access'
      select 'Stanford', from: 'Download access'

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")

      expect(Sdr::Repository).to have_received(:register) do |args|
        access = args[:request_cocina_object].access
        expect(access.view).to eq('stanford')
        expect(access.download).to eq('stanford')
        expect(access.location).to be_nil
      end
    end

    it 'registers a valid cocina object with location-based access' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')
      select 'Location Based', from: 'View access'
      select 'Special collections', from: 'Location'

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")

      expect(Sdr::Repository).to have_received(:register) do |args|
        access = args[:request_cocina_object].access
        expect(access.view).to eq('location-based')
        expect(access.download).to eq('location-based')
        expect(access.location).to eq('spec')
      end
    end

    it 'registers a valid cocina object with an embargo' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')
      choose 'With embargo', allow_label_click: true

      fill_in 'When will this embargo end?', with: Date.new(2040, 6, 1)
      within_fieldset('Access settings during embargo') do
        select 'Dark', from: 'View access'
      end
      within_fieldset('Access settings once embargo ends') do
        select 'Stanford', from: 'View access'
      end

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")

      expect(Sdr::Repository).to have_received(:register) do |args|
        access = args[:request_cocina_object].access
        expect(access.view).to eq('dark')
        expect(access.download).to eq('none')
        expect(access.embargo.releaseDate).to eq(DateTime.parse('2040-06-01T07:00:00Z'))
        expect(access.embargo.view).to eq('stanford')
        expect(access.embargo.download).to eq('stanford')
      end
    end

    it 'registers a valid cocina object without tags' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')

      find_by_id('tags-tab').click
      # Leaving the blank tag row empty.

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")

      expect(Sdr::Repository).to have_received(:register) do |args|
        expect(args[:tags]).to eq([])
      end
    end

    it 'registers a valid cocina object after removing a tag' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')

      find_by_id('tags-tab').click
      fill_in_tag 'item[other_tags_attributes][0][tag]', with: 'Registered By : mjgiarlo'
      click_button 'Add another tag'
      fill_in_tag 'item[other_tags_attributes][1][tag]', with: 'Project : Argo'

      within_fieldset 'Tags' do
        within first('.form-instance') do
          click_button 'Remove'
        end
        expect(page).to have_css('.form-instance', count: 1)
      end

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")

      expect(Sdr::Repository).to have_received(:register) do |args|
        expect(args[:tags]).to eq(['Project : Argo'])
      end
    end

    it 'registers a valid cocina object when project and ticket tags include prefixes' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')

      find_by_id('tags-tab').click
      fill_in_tag 'item[project_tags_attributes][0][tag]', with: 'Project : Argo'
      fill_in_tag 'item[ticket_tags_attributes][0][tag]', with: 'Ticket : ABC-123'

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")

      expect(Sdr::Repository).to have_received(:register) do |args|
        expect(args[:tags]).to eq(['Project : Argo', 'Ticket : ABC-123'])
      end
    end

    it 'registers a valid cocina object after entering multiple tags at once' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')

      find_by_id('tags-tab').click
      # Capybara only takes its fast path for values longer than 30 characters; otherwise it sends
      # the tabs as real keystrokes, which blur the text area. It also sends the first four and
      # last three characters as keystrokes, so keep the delimiters away from both ends.
      fill_in 'Enter multiple tags',
              with: "Registered By : mjgiarlo\tProject : Argo\nTicket : ABC-123\tRemediated By : 5.0.0"

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")

      expect(Sdr::Repository).to have_received(:register) do |args|
        expect(args[:tags]).to eq(['Registered By : mjgiarlo', 'Remediated By : 5.0.0',
                                   'Project : Argo', 'Ticket : ABC-123'])
      end
    end

    it 'shows a validation error for an invalid tag entered at once' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')

      find_by_id('tags-tab').click
      fill_in 'Enter multiple tags', with: "Registered By : mjgiarlo\nproject:Argo"

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_css('#tags-tab.is-invalid')
      find_by_id('tags-tab').click
      expect(page).to have_invalid_feedback('Enter multiple tags',
                                            'These tags are not valid: project:Argo. Each tag needs two or more ' \
                                            'terms separated by " : " (e.g., Project : Maps).')
      expect(page).to have_field('Enter multiple tags', with: "Registered By : mjgiarlo\nproject:Argo")

      expect(Sdr::Repository).not_to have_received(:register)
    end

    it 'registers a valid cocina object with suggested tags' do
      allow(Searchers::TagSuggestions).to receive(:call).with(hash_including(tag_type: 'other'))
                                                        .and_return(['Remediated By : 5.0.0'])
      allow(Searchers::TagSuggestions).to receive(:call).with(hash_including(tag_type: 'project'))
                                                        .and_return(['Argo : Phase 1', 'Argo : Phase 2'])
      allow(Searchers::TagSuggestions).to receive(:call).with(hash_including(tag_type: 'ticket'))
                                                        .and_return(['ARGO-123'])

      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')

      find_by_id('tags-tab').click
      select_tag_suggestion('Remediated By : 5.0.0', query: 'remed', field_name: 'item[other_tags_attributes][0][tag]')
      select_tag_suggestion('Argo : Phase 2', query: 'argo', field_name: 'item[project_tags_attributes][0][tag]')
      click_button 'Add another ticket'
      select_tag_suggestion('ARGO-123', query: 'argo', field_name: 'item[ticket_tags_attributes][1][tag]')

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_current_path("/objects/#{druid}")

      expect(Sdr::Repository).to have_received(:register) do |args|
        expect(args[:tags]).to eq(['Remediated By : 5.0.0', 'Project : Argo : Phase 2', 'Ticket : ARGO-123'])
      end
      expect(Searchers::TagSuggestions).to have_received(:call)
        .with(query: 'remed', tag_type: 'other', user_scope: an_instance_of(Permissions::UserScope))
    end

    it 'does not suggest tags until 3 characters have been entered' do
      allow(Searchers::TagSuggestions).to receive(:call).and_return(['Argo : Phase 1'])

      visit new_item_path

      find_by_id('tags-tab').click
      input = find_tag_select_input('item[project_tags_attributes][0][tag]')
      input.send_keys('ar')
      # Only the option for entering the typed text is shown.
      expect(page).to have_css('.ts-dropdown .create', text: 'ar')
      expect(page).to have_no_css('.ts-dropdown .option:not(.create)')

      input.send_keys('g')
      expect(page).to have_css('.ts-dropdown .option', text: 'Argo : Phase 1')
      expect(Searchers::TagSuggestions).to have_received(:call).once
      expect(Searchers::TagSuggestions).to have_received(:call)
        .with(query: 'arg', tag_type: 'project', user_scope: an_instance_of(Permissions::UserScope))
    end

    context 'when editing entered tags' do
      before do
        allow(Searchers::TagSuggestions).to receive(:call).and_return([])
        allow(Searchers::TagSuggestions).to receive(:call).with(hash_including(tag_type: 'project'))
                                                          .and_return(['Argo : Phase 1', 'Argo : Phase 2'])

        visit new_item_path

        fill_in 'Source ID', with: 'new:source-id'

        find_by_id('description-tab').click
        fill_in 'Title', with: 'The Title'

        find_by_id('rights-tab').click
        select_searchable_option(apo_title, from: 'APO')

        find_by_id('tags-tab').click
      end

      def register
        find_by_id('deposit-tab').click
        click_button('Register only')

        expect(page).to have_current_path("/objects/#{druid}")
      end

      it 'registers a tag edited after returning to the field' do
        fill_in_tag 'item[other_tags_attributes][0][tag]', with: 'Registered By : mjgiarlo'
        click_button 'Add another tag'
        fill_in_tag 'item[other_tags_attributes][1][tag]', with: 'Remediated By : 5.0.0'
        click_button 'Add another tag'
        fill_in_tag 'item[other_tags_attributes][2][tag]', with: 'Cleared'

        # Returning to a field puts its tag back in the text box, with the cursor at the end.
        find_tag_select('item[other_tags_attributes][0][tag]').click
        input = find_tag_select_input('item[other_tags_attributes][0][tag]')
        expect(input.value).to eq('Registered By : mjgiarlo')
        input.send_keys(*([:left] * 'mjgiarlo'.length), 'x')
        expect(input.value).to eq('Registered By : xmjgiarlo')
        # Tab enters the edited tag, and tabbing again leaves the field.
        input.send_keys(:tab)
        expect(find_tag_select_item('item[other_tags_attributes][0][tag]')).to have_text('Registered By : xmjgiarlo')
        input.send_keys(:tab)
        expect(page).to have_no_css('.ts-wrapper.focus')

        # A field returned to and left without changes keeps its tag.
        find_tag_select('item[other_tags_attributes][1][tag]').click
        expect(find_tag_select_input('item[other_tags_attributes][1][tag]').value).to eq('Remediated By : 5.0.0')

        # A field whose text is cleared is left empty.
        find_tag_select('item[other_tags_attributes][2][tag]').click
        input = find_tag_select_input('item[other_tags_attributes][2][tag]')
        input.send_keys(*([:backspace] * 'Cleared'.length))
        expect(input.value).to eq('')

        register

        expect(Sdr::Repository).to have_received(:register) do |args|
          expect(args[:tags]).to eq(['Registered By : xmjgiarlo', 'Remediated By : 5.0.0'])
        end
      end

      it 'registers a suggested tag edited after choosing it' do
        select_tag_suggestion('Argo : Phase 2', query: 'argo', field_name: 'item[project_tags_attributes][0][tag]')

        # Editing the chosen suggestion moves it into the text box.
        expect(find_tag_select_item('item[project_tags_attributes][0][tag]')).to have_text('Argo : Phase 2')
        input = find_tag_select_input('item[project_tags_attributes][0][tag]')
        input.send_keys(*([:left] * 2), 'b')
        expect(input.value).to eq('Argo : Phaseb 2')

        register

        expect(Sdr::Repository).to have_received(:register) do |args|
          expect(args[:tags]).to eq(['Project : Argo : Phaseb 2'])
        end
      end
    end

    it 'registers and redirects to add files' do
      version_service = version_service_double(druid:, open?: true, editable?: true, version: 1,
                                               version_description: 'Initial version')
      allow(Sdr::VersionService).to receive(:new).and_return(version_service)

      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'
      select 'book', from: 'Content type'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      select_searchable_option(apo_title, from: 'APO')

      find_by_id('deposit-tab').click
      click_button('Register and add files')

      expect(page).to have_current_path(edit_content_path(druid))
      expect(page).to have_toast('Item registered.')

      expect(Sdr::Repository).to have_received(:register) do |args|
        request_cocina_object = args[:request_cocina_object]
        expect(request_cocina_object.type).to eq(Cocina::Models::ObjectType.book)
      end
      expect(Sdr::Repository).not_to have_received(:accession)
    end

    it 'cancels item creation' do
      visit new_item_path

      click_and_accept_confirm(I18n.t('edit.cancel_confirm'), find_link('Cancel'))
      expect(page).to have_current_path(root_path)
    end

    it 'cancels item creation returning to referring page' do
      visit root_path
      click_link_or_button 'Item'

      expect(page).to have_link('Cancel')
      click_and_accept_confirm(I18n.t('edit.cancel_confirm'), find_link('Cancel'))
      expect(page).to have_current_path(root_path)
    end
  end

  context 'when invalid' do
    before do
      allow(Sdr::Repository).to receive(:register)
      allow(Sdr::Repository).to receive(:accession)
      allow(Sdr::Repository).to receive(:source_id_exists?).and_return(false)
    end

    it 'shows validation errors and does not register or accession' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'
      # Leaving Title blank.

      find_by_id('deposit-tab').click
      click_button('Register only')

      find_by_id('description-tab').click
      expect(page).to have_invalid_feedback('Title', "can't be blank")

      expect(Sdr::Repository).not_to have_received(:register)
      expect(Sdr::Repository).not_to have_received(:accession)
    end

    it 'requires a FOLIO Instance HRID instead of a title when retrieving the title from the catalog' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      choose 'Retrieve description from FOLIO'
      # Leaving Title and FOLIO Instance HRID blank.

      find_by_id('deposit-tab').click
      click_button('Register only')

      find_by_id('description-tab').click
      expect(page).to have_invalid_feedback('item_catalog_record_id', "can't be blank")

      expect(Sdr::Repository).not_to have_received(:register)
      expect(Sdr::Repository).not_to have_received(:accession)
    end

    it 'requires a description spreadsheet when uploading a description spreadsheet' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      choose 'Upload description spreadsheet'
      # Leaving the spreadsheet unattached.

      find_by_id('deposit-tab').click
      click_button('Register only')

      find_by_id('description-tab').click
      expect(page).to have_invalid_feedback('Upload a CSV file', "can't be blank")

      expect(Sdr::Repository).not_to have_received(:register)
      expect(Sdr::Repository).not_to have_received(:accession)
    end

    it 'shows validation errors for a description spreadsheet without a title column' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      choose 'Upload description spreadsheet'
      attach_file 'Upload a CSV file', file_fixture('item_description_invalid.csv')

      find_by_id('deposit-tab').click
      click_button('Register only')

      find_by_id('description-tab').click
      expect(page).to have_invalid_feedback('Upload a CSV file', 'Title column not found.')

      expect(Sdr::Repository).not_to have_received(:register)
      expect(Sdr::Repository).not_to have_received(:accession)
    end

    context 'when the source ID already exists' do
      before do
        allow(Sdr::Repository).to receive(:source_id_exists?).and_return(true)
      end

      it 'shows a validation error and does not register or accession' do
        visit new_item_path

        fill_in 'Source ID', with: 'new:source-id'

        find_by_id('description-tab').click
        fill_in 'Title', with: 'The Title'

        find_by_id('deposit-tab').click
        click_button('Register only')

        expect(page).to have_invalid_feedback('Source ID', 'already exists')

        expect(Sdr::Repository).not_to have_received(:register)
        expect(Sdr::Repository).not_to have_received(:accession)
      end
    end

    it 'shows validation errors for a malformed tag' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('tags-tab').click
      fill_in_tag 'item[other_tags_attributes][0][tag]', with: 'Registered By'

      find_by_id('deposit-tab').click
      click_button('Register only')

      find_by_id('tags-tab').click
      expect(page).to have_css('.invalid-feedback',
                               text: 'must be a series of 2 or more strings delimited with space-padded colons')
      expect(page).to have_field('item[other_tags_attributes][0][tag]', with: 'Registered By')

      expect(Sdr::Repository).not_to have_received(:register)
      expect(Sdr::Repository).not_to have_received(:accession)
    end

    it 'requires an embargo release date when an embargo is selected' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      choose 'With embargo', allow_label_click: true
      # Leaving the embargo release date blank.

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_invalid_feedback('When will this embargo end?', "can't be blank")

      expect(Sdr::Repository).not_to have_received(:register)
      expect(Sdr::Repository).not_to have_received(:accession)
    end

    it 'requires the embargo release date to be a date in YYYY-MM-DD format' do
      visit new_item_path

      fill_in 'Source ID', with: 'new:source-id'

      find_by_id('description-tab').click
      fill_in 'Title', with: 'The Title'

      find_by_id('rights-tab').click
      choose 'With embargo', allow_label_click: true
      fill_in 'When will this embargo end?', with: '2040-02-30'

      find_by_id('deposit-tab').click
      click_button('Register only')

      expect(page).to have_invalid_feedback('When will this embargo end?', 'must be a date in YYYY-MM-DD format')
      expect(page).to have_field('When will this embargo end?', with: '2040-02-30', visible: :all)

      expect(Sdr::Repository).not_to have_received(:register)
    end
  end

  context 'when retrieving the title for a FOLIO Instance HRID' do
    let(:catalog_record_id) { 'in11403803' }

    before do
      allow(CatalogRepository).to receive(:title).and_return(title)

      visit new_item_path
      find_by_id('description-tab').click
    end

    context 'when entering the title instead' do
      let(:title) { nil }

      it 'does not allow retrieving the title' do
        expect(page).to have_no_button('Preview FOLIO record')
      end
    end

    context 'when the catalog record has a title' do
      let(:title) { 'Pride and prejudice' }

      it 'displays the title as text' do
        choose 'Retrieve description from FOLIO'
        expect(page).to have_no_text(title)

        fill_in 'FOLIO Instance HRID', with: catalog_record_id
        click_button 'Preview FOLIO record'

        expect(page).to have_text("FOLIO title statement: #{title}")
        expect(CatalogRepository).to have_received(:title).with(catalog_record_id:)
      end

      it 'clears the error from a previous submission when the title is retrieved' do
        allow(Sdr::Repository).to receive_messages(register: nil, accession: nil, source_id_exists?: false)

        choose 'Retrieve description from FOLIO'
        # Leaving the HRID blank so that the form is redisplayed with an error for it.
        find_by_id('deposit-tab').click
        click_button('Register only')
        find_by_id('description-tab').click
        expect(page).to have_invalid_feedback('item_catalog_record_id', "can't be blank")

        fill_in 'FOLIO Instance HRID', with: catalog_record_id
        click_button 'Preview FOLIO record'

        expect(page).to have_text("FOLIO title statement: #{title}")
        expect(page).to have_no_css('.invalid-feedback', text: "can't be blank")
        expect(page).to have_no_css('#item_catalog_record_id.is-invalid')
      end

      it 'redisplays the title when the form is redisplayed with validation errors' do
        allow(Sdr::Repository).to receive_messages(register: nil, accession: nil, source_id_exists?: false)

        choose 'Retrieve description from FOLIO'
        fill_in 'FOLIO Instance HRID', with: catalog_record_id
        click_button 'Preview FOLIO record'
        expect(page).to have_text("FOLIO title statement: #{title}")

        # Leaving the APO blank so that the form is redisplayed with an error.
        find_by_id('deposit-tab').click
        click_button('Register only')

        find_by_id('description-tab').click
        expect(page).to have_text("FOLIO title statement: #{title}")
      end

      it 'clears the title when the FOLIO Instance HRID is changed' do
        choose 'Retrieve description from FOLIO'
        fill_in 'FOLIO Instance HRID', with: catalog_record_id
        click_button 'Preview FOLIO record'
        expect(page).to have_text("FOLIO title statement: #{title}")

        fill_in 'FOLIO Instance HRID', with: 'in999'

        expect(page).to have_no_text(title)
        expect(page).to have_no_css('#item_catalog_record_id.is-invalid')
      end
    end

    context 'when the catalog record is not found' do
      before do
        allow(CatalogRepository).to receive(:title).and_raise(CatalogRepository::NotFoundResponse)
      end

      it 'displays an error' do
        choose 'Retrieve description from FOLIO'
        fill_in 'FOLIO Instance HRID', with: catalog_record_id
        click_button 'Preview FOLIO record'

        # Marking the input is what reveals the message, and gives it the server-side red border.
        expect(page).to have_css('#item_catalog_record_id.is-invalid')
        expect(page).to have_invalid_feedback('item_catalog_record_id', 'FOLIO record not found')
        expect(page).to have_no_text('FOLIO title statement')
      end

      it 'replaces the error from a previous submission rather than showing both' do
        allow(Sdr::Repository).to receive_messages(register: nil, accession: nil, source_id_exists?: false)

        choose 'Retrieve description from FOLIO'
        find_by_id('deposit-tab').click
        click_button('Register only')
        find_by_id('description-tab').click
        expect(page).to have_invalid_feedback('item_catalog_record_id', "can't be blank")

        # Retrieving without editing the field, so the field itself fires no change event.
        click_button 'Preview FOLIO record'

        expect(page).to have_invalid_feedback('item_catalog_record_id', 'Enter a FOLIO Instance HRID.')
        expect(page).to have_no_css('.invalid-feedback', text: "can't be blank")
      end
    end
  end
end
