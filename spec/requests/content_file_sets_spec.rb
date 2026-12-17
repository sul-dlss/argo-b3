# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Content file sets' do
  let(:content) { create(:content, druid: 'druid:bc123df4567') }
  let(:content_file_set) { create(:content_file_set, content:, label: 'Original label') }
  let(:content_token) { Rails.application.message_verifier(:argo).generate(content.id, purpose: 'contents') }
  let(:destroy_params) do
    { content_file_set: { content_files_attributes: { '0' => { id: content_file.id, _destroy: 'true' } } } }
  end

  let(:cocina_object) { build(:dro_with_metadata, id: content.druid, type: content_type) }
  let(:content_type) { Cocina::Models::ObjectType.object }

  before do
    sign_in(create(:user))
    allow(Sdr::Repository).to receive(:find).and_return(cocina_object)
  end

  describe 'show' do
    it 'does not show shelve' do
      create(:content_file, content_file_set:, content_file_binary: create(:content_file_binary, content:))

      get content_content_file_set_path(content_token, content_file_set, counter: 0)

      expect(response.body).not_to include('Shelve')
    end

    context 'when a webarchive-binary item' do
      let(:content_type) { Cocina::Models::ObjectType.webarchive_binary }

      it 'shows shelve' do
        create(:content_file, content_file_set:, content_file_binary: create(:content_file_binary, content:))

        get content_content_file_set_path(content_token, content_file_set, counter: 0)

        expect(response.body).to include('Shelve')
      end
    end

    it 'does not reload the structure validation' do
      get content_content_file_set_path(content_token, content_file_set, counter: 0)

      expect(response.body).not_to include('data-controller="frame-reloader"')
    end

    context 'when the structure has just changed' do
      it 'reloads the structure validation' do
        get content_content_file_set_path(content_token, content_file_set, counter: 0, structure_changed: true)

        expect(response.body).to include('data-controller="frame-reloader"')
        expect(response.body).to include(
          %(data-frame-reloader-reloadable-frame-outlet="#structure-validation_content_#{content.id}")
        )
      end
    end
  end

  describe 'update' do
    it 'updates the file set and redirects to show with a toast' do
      patch content_content_file_set_path(content_token, content_file_set, counter: 0),
            params: { content_file_set: { label: 'New label', file_set_type: 'image' } }

      expect(response).to redirect_to(
        content_content_file_set_path(content_token, content_file_set, counter: 0, structure_changed: true)
      )
      expect(flash[:toast]).to eq('Resource updated')
      content_file_set.reload
      expect(content_file_set.label).to eq('New label')
      expect(content_file_set.file_set_type).to eq('image')
    end

    it 'responds with a bad request when the form params are missing' do
      patch content_content_file_set_path(content_token, content_file_set, counter: 0)

      expect(response).to have_http_status(:bad_request)
      expect(content_file_set.reload.label).to eq('Original label')
    end

    context 'when a file is updated' do
      let(:content_file) do
        create(:content_file, content_file_set:,
                              content_file_binary: create(:content_file_binary, content:, mime_type: 'image/tiff'))
      end

      it 'updates the access rights of the file' do
        patch content_content_file_set_path(content_token, content_file_set, counter: 0),
              params: { content_file_set: { content_files_attributes: { '0' => { id: content_file.id,
                                                                                 view: 'stanford',
                                                                                 download: 'stanford',
                                                                                 publish: '0',
                                                                                 preserve: '1' } } } }

        expect(response).to redirect_to(
          content_content_file_set_path(content_token, content_file_set, counter: 0, structure_changed: true)
        )
        expect(content_file.reload).to have_attributes(view: 'stanford', download: 'stanford',
                                                       publish: false, preserve: true, shelve: false)
      end
    end

    context 'when a file of a webarchive-binary item is updated' do
      let(:content_type) { Cocina::Models::ObjectType.webarchive_binary }
      let(:content_file) do
        create(:content_file, content_file_set:,
                              content_file_binary: create(:content_file_binary, content:,
                                                                                mime_type: 'application/warc'))
      end

      it 'saves shelve separately from publish' do
        patch content_content_file_set_path(content_token, content_file_set, counter: 0),
              params: { content_file_set: { content_files_attributes: { '0' => { id: content_file.id,
                                                                                 publish: '0',
                                                                                 shelve: '1',
                                                                                 preserve: '1' } } } }

        expect(content_file.reload).to have_attributes(publish: false, preserve: true, shelve: true)
      end

      it 'edits shelve when re-rendering the edit form' do
        patch content_content_file_set_path(content_token, content_file_set, counter: 0),
              params: { content_file_set: { content_files_attributes: { '0' => { id: content_file.id,
                                                                                 mime_type: ' ' } } } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('Shelve')
      end
    end

    context 'when webarchive-binary is selected while managing files' do
      let(:content) do
        create(:content, druid: 'druid:bc123df4567', content_type: Cocina::Models::ObjectType.webarchive_binary)
      end
      let(:content_file) do
        create(:content_file, content_file_set:,
                              content_file_binary: create(:content_file_binary, content:,
                                                                                mime_type: 'application/warc'))
      end

      it 'edits shelve, since the selected content type decides' do
        get edit_content_content_file_set_path(content_token, content_file_set, counter: 0)

        expect(response.body).to include('Shelve')
      end
    end

    context 'when the file set belongs to a different content' do
      let(:other_content) { create(:content, druid: 'druid:df456gh7890') }
      let(:content_token) { Rails.application.message_verifier(:argo).generate(other_content.id, purpose: 'contents') }

      it 'returns forbidden' do
        patch content_content_file_set_path(content_token, content_file_set, counter: 0),
              params: { content_file_set: { label: 'New label' } }

        expect(response).to have_http_status(:forbidden)
        expect(content_file_set.reload.label).to eq('Original label')
      end
    end

    { '1' => true, '0' => false }.each do |submitted_value, expected_value|
      context "when corrected for accessibility is submitted as #{submitted_value}" do
        let(:content_file) do
          create(:content_file, content_file_set:, corrected_for_accessibility: !expected_value,
                                content_file_binary: create(:content_file_binary, content:, mime_type: 'image/tiff'))
        end

        it 'saves the checkbox value' do
          patch content_content_file_set_path(content_token, content_file_set, counter: 0),
                params: { content_file_set: { content_files_attributes: {
                  '0' => { id: content_file.id, corrected_for_accessibility: submitted_value }
                } } }

          expect(response).to redirect_to(
            content_content_file_set_path(content_token, content_file_set, counter: 0, structure_changed: true)
          )
          expect(content_file.reload.corrected_for_accessibility).to be expected_value
        end
      end
    end

    context 'when the update is invalid' do
      let(:content_file) { create(:content_file, content_file_set:) }

      it 're-renders the edit form' do
        patch content_content_file_set_path(content_token, content_file_set, counter: 0),
              params: { content_file_set: { label: 'New label',
                                            content_files_attributes: { '0' => { id: content_file.id,
                                                                                 mime_type: ' ' } } } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('Save')
        expect(flash[:toast]).to be_nil
        expect(content_file_set.reload.label).to eq('Original label')
      end
    end

    context 'when a file language is updated' do
      let(:content_file) do
        create(:content_file, content_file_set:,
                              content_file_binary: create(:content_file_binary, content:, mime_type: 'image/tiff'))
      end

      def update_language(language_tag)
        patch content_content_file_set_path(content_token, content_file_set, counter: 0),
              params: { content_file_set: { content_files_attributes: { '0' => { id: content_file.id,
                                                                                 language_tag: } } } }
      end

      it 'saves an RFC 4646 language tag' do
        update_language('fr-CA')

        expect(response).to have_http_status(:redirect)
        expect(content_file.reload.language_tag).to eq('fr-CA')
      end

      it 're-renders the edit form with an error for a language tag that is not RFC 4646' do
        update_language('es_MX')

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('is not a valid RFC 4646 language tag (e.g., en or en-US)')
        expect(content_file.reload.language_tag).to be_nil
      end
    end

    context 'when neither publish nor preserve is selected' do
      let(:content_file) do
        create(:content_file, content_file_set:, publish: true, preserve: true, shelve: true,
                              content_file_binary: create(:content_file_binary, content:, mime_type: 'image/tiff'))
      end

      it 're-renders the edit form with a single error for the file and saves nothing' do
        patch content_content_file_set_path(content_token, content_file_set, counter: 0),
              params: { content_file_set: { label: 'New label',
                                            content_files_attributes: { '0' => { id: content_file.id,
                                                                                 publish: '0', preserve: '0',
                                                                                 use: 'supplement' } } } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body.scan('Select publish, preserve, or both.').size).to eq(1)
        expect(content_file.reload).to have_attributes(publish: true, preserve: true, shelve: true, use: nil)
        expect(content_file_set.reload.label).not_to eq('New label')
      end
    end

    context 'when a file is deleted' do
      let(:content_file) { create(:content_file, content_file_set:, position: 1) }

      before do
        create(:content_file, content_file_set:, position: 2,
                              content_file_binary: create(:content_file_binary, content:, filepath: 'image2.tif',
                                                                                mime_type: 'image/tiff'))
      end

      it 'redirects to show with a reload of the structure validation' do
        patch content_content_file_set_path(content_token, content_file_set, counter: 0),
              params: destroy_params

        expect(response).to redirect_to(
          content_content_file_set_path(content_token, content_file_set, counter: 0, structure_changed: true)
        )
        follow_redirect!
        expect(response.body)
          .to include(%(frame-reloader-reloadable-frame-outlet="#structure-validation_content_#{content.id}"))
      end
    end

    context 'when every file is deleted' do
      let(:content_file) { create(:content_file, content_file_set:) }

      it 'removes the resource and refreshes the page' do
        patch content_content_file_set_path(content_token, content_file_set, counter: 0),
              params: destroy_params,
              headers: { 'Accept' => 'text/vnd.turbo-stream.html, text/html' }

        expect(response.media_type).to eq('text/vnd.turbo-stream.html')
        expect(response.body).to include('<turbo-stream action="refresh"')
        expect(response.body).to include('Resource deleted')
        expect(ContentFileSet.exists?(content_file_set.id)).to be false
      end
    end
  end

  describe 'update with files to add' do
    let(:content_type) { Cocina::Models::ObjectType.book }
    let(:content_file_set) { create(:content_file_set, content:, file_set_type: 'page', label: 'Page 1') }

    before do
      create(:content_file, content_file_set:, label: 'page1.tif',
                            content_file_binary: create(:content_file_binary, content:, filepath: 'page1.tif',
                                                                              mime_type: 'image/tiff'))
    end

    def upload(filename, text = 'text')
      Rack::Test::UploadedFile.new(StringIO.new(text), 'application/octet-stream', original_filename: filename)
    end

    def add_files(*files, label: 'Page 1')
      patch content_content_file_set_path(content_token, content_file_set, counter: 0),
            params: { content_file_set: { label:, new_files: ['', *files] } }
    end

    it 'adds the files after the existing files, with the attributes that appending gives them' do
      add_files(upload('page1.txt'), upload('page1.xml', '<alto/>'))

      expect(response).to have_http_status(:redirect)
      expect(content_file_set.content_files.reload.map(&:filepath)).to eq(%w[page1.tif page1.txt page1.xml])
      expect(content.content_files.find_by(label: 'page1.xml')).to have_attributes(use: 'transcription')
      content_file_binary = content.content_file_binaries.find_by(filepath: 'page1.xml')
      expect(content_file_binary).to have_attributes(file_location: 'attached', size: 7)
      expect(content_file_binary.file.download).to eq('<alto/>')
    end

    it 'ignores junk files' do
      add_files(upload('.DS_Store'), upload('Thumbs.db'), upload('page1.txt'))

      expect(response).to have_http_status(:redirect)
      expect(content.content_file_binaries.pluck(:filepath)).to contain_exactly('page1.tif', 'page1.txt')
    end

    it 'keeps the resource when its only file is removed while files are added' do
      patch content_content_file_set_path(content_token, content_file_set, counter: 0),
            params: { content_file_set: { new_files: [upload('page2.txt')],
                                          content_files_attributes: {
                                            '0' => { id: content_file_set.content_files.first.id, _destroy: 'true' }
                                          } } }

      expect(response).to have_http_status(:redirect)
      expect(content_file_set.content_files.reload.map(&:filepath)).to eq(['page2.txt'])
    end

    context 'when the first file is in a folder' do
      let(:content_type) { Cocina::Models::ObjectType.object }

      before do
        content_file_set.content_files.first.content_file_binary.update!(filepath: 'folder1/page1.tif')
      end

      it 'adds the files to the folder' do
        add_files(upload('notes.txt'))

        expect(content_file_set.content_files.reload.map(&:filepath)).to eq(%w[folder1/page1.tif folder1/notes.txt])
      end
    end

    context 'when a filepath is already used in the item' do
      before do
        create(:content_file_binary, content:, filepath: 'page1.txt')
      end

      it 're-renders the edit form with an error for each file and saves nothing' do
        add_files(upload('page1.tif'), upload('page1.txt'), upload('page1.xml'), label: 'New label')

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include(
          "page1.tif: A file with this name already exists. Remove it first to replace it.\n" \
          'page1.txt: A file with this name already exists. Remove it first to replace it.'
        )
        expect(content.content_file_binaries.pluck(:filepath)).to contain_exactly('page1.tif', 'page1.txt')
        expect(content_file_set.reload.label).to eq('Page 1')
      end
    end
  end

  describe 'destroy' do
    before do
      create(:content_file, content_file_set:)
    end

    it 'deletes the resource and redirects to the structure step' do
      delete content_content_file_set_path(content_token, content_file_set)

      expect(response).to redirect_to(edit_content_path('druid:bc123df4567'))
      expect(response).to have_http_status(:see_other)
      expect(flash[:toast]).to eq('Resource deleted')
      expect(ContentFileSet.exists?(content_file_set.id)).to be false
    end

    context 'when the content is busy' do
      let(:content) { create(:content, druid: 'druid:bc123df4567', structuring_state: 'structuring') }

      it 'refreshes the page without deleting' do
        delete content_content_file_set_path(content_token, content_file_set),
               headers: { 'Accept' => 'text/vnd.turbo-stream.html, text/html' }

        expect(response).to have_http_status(:conflict)
        expect(response.body).to include('<turbo-stream action="refresh"')
        expect(ContentFileSet.exists?(content_file_set.id)).to be true
      end
    end

    context 'when the file set belongs to a different content' do
      let(:other_content) { create(:content, druid: 'druid:df456gh7890') }
      let(:content_token) { Rails.application.message_verifier(:argo).generate(other_content.id, purpose: 'contents') }

      it 'returns forbidden' do
        delete content_content_file_set_path(content_token, content_file_set)

        expect(response).to have_http_status(:forbidden)
        expect(ContentFileSet.exists?(content_file_set.id)).to be true
      end
    end
  end

  describe 'move' do
    let!(:first_content_file_set) { create(:content_file_set, content:, position: 1, label: 'First') }
    let!(:second_content_file_set) { create(:content_file_set, content:, position: 2, label: 'Second') }
    let!(:third_content_file_set) { create(:content_file_set, content:, position: 3, label: 'Third') }

    def move(content_file_set, direction:)
      patch move_content_content_file_set_path(content_token, content_file_set, direction:)
    end

    it 'moves the resource up and redirects to the structure step' do
      move(second_content_file_set, direction: 'up')

      expect(response).to redirect_to(edit_content_path('druid:bc123df4567'))
      expect(response).to have_http_status(:see_other)
      expect(flash[:toast]).to eq('Resource moved')
      expect(content.content_file_sets.pluck(:label)).to eq(%w[Second First Third])
    end

    it 'moves the resource down' do
      move(second_content_file_set, direction: 'down')

      expect(content.content_file_sets.pluck(:label)).to eq(%w[First Third Second])
    end

    it 'does not move the first resource up or the last resource down' do
      move(first_content_file_set, direction: 'up')
      move(third_content_file_set, direction: 'down')

      expect(content.content_file_sets.pluck(:label)).to eq(%w[First Second Third])
      expect(content.content_file_sets.pluck(:position)).to eq([1, 2, 3])
    end

    it 'rejects an unknown direction' do
      move(second_content_file_set, direction: 'sideways')

      expect(response).to have_http_status(:bad_request)
      expect(content.content_file_sets.pluck(:label)).to eq(%w[First Second Third])
    end

    context 'when the file set belongs to a different content' do
      let(:other_content) { create(:content, druid: 'druid:df456gh7890') }
      let(:content_token) { Rails.application.message_verifier(:argo).generate(other_content.id, purpose: 'contents') }

      it 'returns forbidden' do
        move(second_content_file_set, direction: 'up')

        expect(response).to have_http_status(:forbidden)
        expect(content.content_file_sets.pluck(:label)).to eq(%w[First Second Third])
      end
    end
  end
end
