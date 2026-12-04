# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Show files' do
  let(:druid) { 'druid:bc123df4567' }
  let(:token) do
    Rails.application.message_verifier(:argo).generate(druid, purpose: 'show', expires_at: 1.week.from_now.end_of_day)
  end
  let(:invalid_token) { 'not-a-valid-token' }
  let(:cocina_object) { Cocina::Models.with_metadata(Cocina::Models.build(cocina_hash), 'abc123') }
  let(:cocina_object_without_contains) do
    Cocina::Models.with_metadata(Cocina::Models.build(cocina_hash.merge(structural: {})), 'abc123')
  end
  let(:cocina_hash) do
    {
      type: Cocina::Models::ObjectType.image,
      externalIdentifier: druid,
      version: 1,
      access: {
        view: 'world',
        download: 'world'
      },
      administrative: {
        hasAdminPolicy: 'druid:fh940mz2717'
      },
      description: {
        title: [
          {
            value: 'Show files test object'
          }
        ],
        purl: 'https://purl.stanford.edu/bc123df4567',
        access: {
          digitalRepository: [
            {
              value: 'Stanford Digital Repository'
            }
          ]
        }
      },
      identification: {
        sourceId: 'foo:129'
      },
      structural: {
        contains: [
          {
            type: Cocina::Models::FileSetType.image,
            externalIdentifier: 'https://cocina.sul.stanford.edu/fileSet/e43590ae-abf9-4a5c-88f2-a8627969dc23',
            label: 'Image 1',
            version: 1,
            structural: {
              contains: [
                {
                  type: Cocina::Models::ObjectType.file,
                  externalIdentifier: 'https://cocina.sul.stanford.edu/file/de24d694-2fe8-41a5-9113-ae6adf4506fd',
                  label: 'Image 1 file',
                  filename: 'folder1/bc123df4567_0001.tiff',
                  version: 1,
                  hasMessageDigests: [],
                  access: {
                    view: 'world',
                    download: 'world'
                  },
                  administrative: {
                    publish: true,
                    sdrPreserve: true,
                    shelve: true
                  }
                }
              ]
            }
          }
        ]
      }
    }
  end

  let(:user) { create(:user) }
  let(:object_type) { 'item' }
  let(:version_service) { version_service_double(open?: false, closeable?: false, closed?: true, openable?: true) }

  before do
    sign_in(user)
    allow(Sdr::Repository).to receive(:find).with(druid:, without_structural_contains: true)
                                            .and_return(cocina_object_without_contains)
    allow(Sdr::Repository).to receive(:find).with(druid:, without_structural_contains: false).and_return(cocina_object)
    allow(Sdr::Repository).to receive(:find_solr).with(druid:).and_return(build(:solr_item, druid:, object_type:))
    allow(Sdr::VersionService).to receive(:new).with(druid:).and_return(version_service)
    allow(Sdr::WorkflowService).to receive(:process_errors_for).with(druid:).and_return([])
  end

  describe 'GET /objects/:druid/files' do
    it 'renders the files within their folders' do
      get "/objects/#{token}/files"

      expect(response).to have_http_status(:ok)
      page = Capybara.string(response.body)
      expect(page).to have_css('h2', text: 'Files (1)')
      expect(page).to have_css('tr[data-sdr-treegrid-key="folder1"][aria-expanded="false"] th', text: 'folder1')
      expect(page).to have_css('tr[aria-level="2"][hidden] th', text: 'bc123df4567_0001.tiff', visible: :all)
      expect(Sdr::Repository).to have_received(:find).with(druid:, without_structural_contains: false)
    end

    it 'renders the download files bulk action button' do
      get "/objects/#{token}/files"

      expect(Capybara.string(response.body)).to have_button('Start download files bulk action', disabled: false)
    end

    context 'when the immutable Content already exists for the lock' do
      before do
        Contents::Builder.call(cocina_object:)
        allow(Contents::Builder).to receive(:find_or_create)
      end

      it 'renders the existing Content without building one' do
        get "/objects/#{token}/files"

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('bc123df4567_0001.tiff')
        expect(Contents::Builder).not_to have_received(:find_or_create)
        expect(Sdr::Repository).not_to have_received(:find).with(druid:, without_structural_contains: false)
      end
    end

    context 'when the user can edit the item' do
      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      end

      it 'renders an enabled manage files button after the download button that opens on add and edit files' do
        get "/objects/#{token}/files"

        page = Capybara.string(response.body)
        expect(page).to have_css('h2', text: 'Files (1)')
        expect(page).to have_link('Edit files and structure', href: "/contents/#{druid}/edit?open_on=files")
        expect(page.all('turbo-frame form button, turbo-frame a.btn').first(2).map { |button| button.text.strip })
          .to eq(['Start download files bulk action', 'Edit files and structure'])
      end
    end

    context 'when the user can edit the item but its version is not editable' do
      let(:version_service) { version_service_double(editable?: false, version: 2) }

      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      end

      it 'renders a disabled manage files button' do
        get "/objects/#{token}/files"

        page = Capybara.string(response.body)
        expect(page).to have_css('a.disabled[aria-disabled="true"]', text: 'Edit files and structure')
        expect(page).to have_no_link('Edit files and structure')
      end
    end

    context 'when the user cannot edit the item' do
      it 'renders a disabled manage files button' do
        get "/objects/#{token}/files"

        expect(Capybara.string(response.body)).to have_css('a.disabled[aria-disabled="true"]',
                                                           text: 'Edit files and structure')
      end
    end

    context 'when the object is an agreement the user can edit' do
      let(:object_type) { 'agreement' }

      before do
        create(:permission, :edit, workgroup: user.groups.first, target_druid: druid)
      end

      it 'renders an enabled manage files button after the download button' do
        get "/objects/#{token}/files"

        page = Capybara.string(response.body)
        expect(page).to have_css('h2', text: 'Files (1)')
        expect(page).to have_link('Edit files and structure', href: "/contents/#{druid}/edit?open_on=files")
        expect(page.all('turbo-frame form button, turbo-frame a.btn').first(2).map { |button| button.text.strip })
          .to eq(['Start download files bulk action', 'Edit files and structure'])
      end
    end

    it 'raises when token verification fails' do
      get "/objects/#{invalid_token}/files"

      expect(response).to have_http_status(:forbidden)
    end
  end
end
