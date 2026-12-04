# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ContentFileSetForm do
  subject(:form) { described_class.from_model(content_file_set).tap { it.saved_cocina_object = cocina_object } }

  let(:content) { create(:content, druid: 'druid:bc123df4567') }
  let(:cocina_object) { build(:dro_with_metadata, id: content.druid, type: content_type) }
  let(:content_type) { Cocina::Models::ObjectType.object }
  let(:content_file_set) { create(:content_file_set, content:, label: 'Original label', file_set_type: 'file') }
  let!(:content_file) do
    create(:content_file, content_file_set:, position: 1, use: 'transcription',
                          content_file_binary: create(:content_file_binary, content:, mime_type: 'image/tiff'))
  end
  let!(:other_content_file) do
    create(:content_file, content_file_set:, position: 2,
                          content_file_binary: create(:content_file_binary, content:, filepath: 'image2.tif',
                                                                            mime_type: 'image/tiff'))
  end

  describe '#save' do
    it 'updates the file set and its files' do
      form.assign_attributes(label: 'New label', file_set_type: 'image',
                             content_files_attributes: [{ id: content_file.id, use: 'caption',
                                                          mime_type: ' image/jp2 ' }])

      expect(form.save).to be true
      expect(content_file_set.reload).to have_attributes(label: 'New label', file_set_type: 'image')
      expect(content_file.reload.use).to eq('caption')
      expect(content_file.content_file_binary.mime_type).to eq('image/jp2')
    end

    it 'updates the language of a file' do
      form.assign_attributes(content_files_attributes: [{ id: content_file.id, language_tag: ' en-US ' }])

      expect(form.save).to be true
      expect(content_file.reload.language_tag).to eq('en-US')
    end

    it 'normalizes a blank use to nil' do
      form.assign_attributes(content_files_attributes: [{ id: content_file.id, use: ' ' }])

      form.save

      expect(content_file.reload.use).to be_nil
    end

    context 'when a file is deleted' do
      before do
        # A file being deleted does not need a mime type.
        form.assign_attributes(content_files_attributes: [{ id: content_file.id, mime_type: '', _destroy: 'true' }])
      end

      it 'deletes the file and its unreferenced binary' do
        expect(form.save).to be true

        expect(ContentFile.exists?(content_file.id)).to be false
        expect(ContentFileBinary.exists?(content_file.content_file_binary_id)).to be false
        expect(form.content_file_set_destroyed?).to be false
        expect(ContentFile.exists?(other_content_file.id)).to be true
      end
    end

    context 'when a deleted file shares its binary with another file' do
      let(:other_content_file_set) { create(:content_file_set, content:, position: 2) }

      before do
        create(:content_file, content_file_set: other_content_file_set,
                              content_file_binary: content_file.content_file_binary)
        form.assign_attributes(content_files_attributes: [{ id: content_file.id, _destroy: 'true' }])
      end

      it 'keeps the binary' do
        form.save

        expect(ContentFile.exists?(content_file.id)).to be false
        expect(ContentFileBinary.exists?(content_file.content_file_binary_id)).to be true
      end
    end

    context 'when every file is deleted' do
      before do
        form.assign_attributes(content_files_attributes: [{ id: content_file.id, _destroy: 'true' },
                                                          { id: other_content_file.id, _destroy: 'true' }])
      end

      it 'deletes the file set' do
        expect(form.save).to be true

        expect(ContentFileSet.exists?(content_file_set.id)).to be false
        expect(form.content_file_set_destroyed?).to be true
      end
    end

    context 'when the file set has no files' do
      let(:content_file_set) { create(:content_file_set, content:, label: 'Original label') }
      let!(:content_file) { nil }
      let!(:other_content_file) { nil }

      it 'does not delete the file set' do
        form.assign_attributes(label: 'New label')

        expect(form.save).to be true
        expect(content_file_set.reload.label).to eq('New label')
      end
    end

    context 'when a deleted file has been staged' do
      let(:staging_filepath) do
        StagingSupport.staging_filepath(druid: content.druid, filepath: content_file.content_file_binary.filepath)
      end

      before do
        content_file.content_file_binary.update!(file_location: 'stage')
        FileUtils.mkdir_p(File.dirname(staging_filepath))
        FileUtils.touch(staging_filepath)
        form.assign_attributes(content_files_attributes: [{ id: content_file.id, _destroy: 'true' }])
      end

      after do
        FileUtils.rm_f(staging_filepath)
      end

      it 'keeps the staged file' do
        form.save

        expect(File.exist?(staging_filepath)).to be true
      end
    end

    context 'when a file does not belong to the file set' do
      let(:unrelated_content_file) { create(:content_file) }

      before do
        form.assign_attributes(content_files_attributes: [{ id: unrelated_content_file.id, _destroy: 'true' }])
      end

      it 'raises and does not delete the file' do
        expect { form.save }.to raise_error(ActiveRecord::RecordNotFound)

        expect(ContentFile.exists?(unrelated_content_file.id)).to be true
      end
    end

    it 'updates the access rights of a file' do
      form.assign_attributes(content_files_attributes: [{ id: content_file.id, view: 'stanford',
                                                          download: 'stanford' }])

      expect(form.save).to be true
      expect(content_file.reload).to have_attributes(view: 'stanford', download: 'stanford', location: nil)
    end

    it 'updates location-based access rights of a file' do
      form.assign_attributes(content_files_attributes: [{ id: content_file.id, view: 'location-based',
                                                          download: 'none', location: 'spec' }])

      expect(form.save).to be true
      expect(content_file.reload).to have_attributes(view: 'location-based', download: 'none', location: 'spec')
    end

    context 'when the access rights change from location-based and no location is submitted' do
      before do
        content_file.update!(view: 'location-based', download: 'location-based', location: 'spec')
        form.assign_attributes(content_files_attributes: [{ id: content_file.id, view: 'world', download: 'world' }])
      end

      it 'clears the location' do
        expect(form.save).to be true
        expect(content_file.reload).to have_attributes(view: 'world', download: 'world', location: nil)
      end
    end

    context 'when the view is citation-only' do
      before do
        form.assign_attributes(content_files_attributes: [{ id: content_file.id, view: 'citation-only',
                                                            download: 'none' }])
      end

      it 'is invalid and does not save' do
        expect(form.save).to be false

        expect(form.errors.attribute_names).to include(:'content_files[0].view')
        expect(content_file.reload.view).to eq('world')
      end
    end

    [
      ['1', '1', { publish: true, preserve: true, shelve: true }],
      ['1', '0', { publish: true, preserve: false, shelve: true }],
      ['0', '1', { publish: false, preserve: true, shelve: false }]
    ].each do |publish, preserve, expected_attributes|
      it "saves publish, preserve, and shelve for publish #{publish} and preserve #{preserve}" do
        form.assign_attributes(content_files_attributes: [{ id: content_file.id, publish:, preserve: }])

        expect(form.save).to be true
        expect(content_file.reload).to have_attributes(expected_attributes)
      end
    end

    it 'ignores a submitted shelve, since shelve follows publish' do
      form.assign_attributes(content_files_attributes: [{ id: content_file.id, publish: '0', preserve: '1',
                                                          shelve: '1' }])

      expect(form.save).to be true
      expect(content_file.reload).to have_attributes(publish: false, preserve: true, shelve: false)
    end

    context 'when shelve is separate from publish (webarchive-binary)' do
      let(:content_type) { Cocina::Models::ObjectType.webarchive_binary }

      [
        ['0', '1', { publish: false, shelve: true }],
        ['1', '0', { publish: true, shelve: false }]
      ].each do |publish, shelve, expected_attributes|
        it "saves shelve #{shelve} with publish #{publish}" do
          form.assign_attributes(content_files_attributes: [{ id: content_file.id, publish:, shelve:,
                                                              preserve: '1' }])

          expect(form.save).to be true
          expect(content_file.reload).to have_attributes(preserve: true, **expected_attributes)
        end
      end

      it 'requires publish or preserve for a file that is shelved only' do
        form.assign_attributes(content_files_attributes: [{ id: content_file.id, publish: '0', shelve: '1',
                                                            preserve: '0' }])

        expect(form.save).to be false
        expect(form.errors.attribute_names).to include(:'content_files[0].publish')
      end
    end

    context 'when a file is neither published nor preserved' do
      before do
        content_file.update!(publish: false, preserve: false, shelve: false)
      end

      it 'is invalid until publish or preserve is selected' do
        form.assign_attributes(label: 'New label')

        expect(form.save).to be false
        expect(form.errors.attribute_names).to include(:'content_files[0].publish')
        expect(content_file_set.reload.label).to eq('Original label')
      end

      it 'can be deleted without selecting publish or preserve' do
        form.assign_attributes(content_files_attributes: [{ id: content_file.id, _destroy: 'true' }])

        expect(form.save).to be true
        expect(ContentFile.exists?(content_file.id)).to be false
      end
    end

    context 'when a mime type is blank' do
      before do
        form.assign_attributes(label: 'New label', content_files_attributes: [{ id: content_file.id, mime_type: ' ' }])
      end

      it 'is invalid and does not save' do
        expect(form.save).to be false

        expect(form.errors.attribute_names).to include(:'content_files[0].mime_type')
        expect(content_file_set.reload.label).to eq('Original label')
        expect(content_file.content_file_binary.reload.mime_type).to eq('image/tiff')
      end
    end
  end

  describe '#destroy' do
    it 'deletes the file set, its files, and their unreferenced binaries' do
      form.destroy

      expect(ContentFileSet.exists?(content_file_set.id)).to be false
      expect(ContentFile.where(id: [content_file.id, other_content_file.id])).to be_empty
      expect(ContentFileBinary.where(id: [content_file.content_file_binary_id,
                                          other_content_file.content_file_binary_id])).to be_empty
    end

    context 'when a file shares its binary with another file set' do
      let(:other_content_file_set) { create(:content_file_set, content:, position: 2) }

      before do
        create(:content_file, content_file_set: other_content_file_set,
                              content_file_binary: content_file.content_file_binary)
      end

      it 'keeps the shared binary' do
        form.destroy

        expect(ContentFileBinary.exists?(content_file.content_file_binary_id)).to be true
        expect(ContentFileBinary.exists?(other_content_file.content_file_binary_id)).to be false
      end
    end

    context 'when the file set has no files' do
      let(:content_file_set) { create(:content_file_set, content:) }
      let!(:content_file) { nil }
      let!(:other_content_file) { nil }

      it 'deletes the file set' do
        form.destroy

        expect(ContentFileSet.exists?(content_file_set.id)).to be false
      end
    end

    context 'when a file has been staged' do
      let(:staging_filepath) do
        StagingSupport.staging_filepath(druid: content.druid, filepath: content_file.content_file_binary.filepath)
      end

      before do
        content_file.content_file_binary.update!(file_location: 'stage')
        FileUtils.mkdir_p(File.dirname(staging_filepath))
        FileUtils.touch(staging_filepath)
      end

      after do
        FileUtils.rm_f(staging_filepath)
      end

      it 'keeps the staged file' do
        form.destroy

        expect(File.exist?(staging_filepath)).to be true
      end
    end
  end
end
