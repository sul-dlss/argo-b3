# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ContentsItemForm do
  subject(:contents_item_form) { described_class.build_from_cocina_object(cocina_object) }

  let(:cocina_object) do
    build(:dro_with_metadata, type: Cocina::Models::ObjectType.book)
      .then { |dro| dro.new(structural: dro.structural.new(hasMemberOrders: [{ viewingDirection: 'right-to-left' }])) }
  end
  # Defaults to the initial version, for which a version description is not required.
  let(:version_service) do
    version_service_double(open?: true, version: 1, version_description: 'Initial version')
  end

  before do
    allow(Sdr::VersionService).to receive(:new).and_return(version_service)
  end

  describe '.permitted_params' do
    it 'permits the content type, viewing direction, text extraction settings, version description, new user ' \
       'version, recipients, and access' do
      expect(described_class.permitted_params).to eq([:content_type, :viewing_direction, :perform_ocr,
                                                      :perform_speech_to_text, :version_description,
                                                      :overwrite_file_access, :new_user_version,
                                                      { ocr_languages: [] }, { recipient_ids: [] },
                                                      :with_embargo, :embargo_release_date, :access_view,
                                                      :access_download, :access_location, :embargo_view,
                                                      :embargo_download, :embargo_location])
    end
  end

  describe '.for_manage_files' do
    let(:content) do
      create(:content, :mutable, druid: cocina_object.externalIdentifier, lock: cocina_object.lock,
                                 content_type: Cocina::Models::ObjectType.image, access_view: 'stanford',
                                 access_download: 'stanford', with_embargo: false, overwrite_file_access: true,
                                 perform_ocr: true, ocr_languages: ['English'])
    end

    it 'applies the saved item details and then the submitted params' do
      form = described_class.for_manage_files(cocina_object, version_service:, content:,
                                                             params: { access_view: 'world', access_download: 'world' })

      expect(form).to have_attributes(content:, content_type: Cocina::Models::ObjectType.image, access_view: 'world',
                                      perform_ocr: true, ocr_languages: ['English'])
      expect(form).to be_changed
    end
  end

  describe '#item_details_valid?' do
    let(:version_service) { version_service_double(open?: true, version: 2, version_description: nil) }

    before { contents_item_form.version_service = version_service }

    it 'ignores the version description, which is entered on the deposit step' do
      expect(contents_item_form.item_details_valid?).to be true
    end

    it 'is false with invalid item details' do
      contents_item_form.update(perform_ocr: true, ocr_languages: [])

      expect(contents_item_form.item_details_valid?).to be false
      expect(contents_item_form.errors.attribute_names).to eq([:ocr_languages])
    end
  end

  describe 'with_embargo' do
    context 'without an embargo' do
      it 'is without embargo' do
        expect(contents_item_form.with_embargo).to be false
      end
    end

    context 'with an embargo' do
      let(:cocina_object) do
        embargo = { releaseDate: '2030-01-01T00:00:00Z', view: 'world', download: 'world' }
        build(:dro_with_metadata).new(access: { view: 'stanford', download: 'stanford', embargo: })
      end

      it 'is with embargo' do
        expect(contents_item_form.with_embargo).to be true
        expect(contents_item_form.embargo_release_date).to eq(Time.zone.parse('2030-01-01'))
      end
    end
  end

  context 'when changing to a content type that has viewing directions' do
    before do
      contents_item_form.update(content_type: Cocina::Models::ObjectType.image)
    end

    it 'retains the viewing direction' do
      expect(contents_item_form).to be_valid
      expect(contents_item_form.viewing_direction).to eq('right-to-left')
    end
  end

  context 'when changing to a content type that does not have viewing directions' do
    before do
      contents_item_form.update(content_type: Cocina::Models::ObjectType.map)
    end

    it 'clears the viewing direction' do
      expect(contents_item_form).to be_valid
      expect(contents_item_form.viewing_direction).to be_nil
    end
  end

  context 'when running OCR' do
    before do
      contents_item_form.update(perform_ocr: true, ocr_languages: ['', 'English'])
    end

    it 'retains the languages, less the blank value submitted by the select' do
      expect(contents_item_form).to be_valid
      expect(contents_item_form.perform_ocr).to be true
      expect(contents_item_form.ocr_languages).to eq(['English'])
    end

    it 'does not change the form' do
      expect(contents_item_form).not_to be_changed
    end
  end

  context 'when not running OCR' do
    before do
      contents_item_form.update(perform_ocr: false, ocr_languages: ['English'])
    end

    it 'clears the languages' do
      expect(contents_item_form).to be_valid
      expect(contents_item_form.ocr_languages).to eq([])
    end
  end

  context 'when running OCR without a language' do
    before do
      contents_item_form.update(perform_ocr: true, ocr_languages: [])
    end

    it 'is not valid' do
      expect(contents_item_form).not_to be_valid
      expect(contents_item_form.errors[:ocr_languages]).to be_present
    end
  end

  context 'when changing to a content type that cannot be OCRed' do
    before do
      contents_item_form.update(content_type: Cocina::Models::ObjectType.map, perform_ocr: true,
                                ocr_languages: ['English'])
    end

    it 'clears the OCR settings' do
      expect(contents_item_form).to be_valid
      expect(contents_item_form.perform_ocr).to be false
      expect(contents_item_form.ocr_languages).to eq([])
    end
  end

  context 'when changing to media with speech to text requested' do
    before do
      contents_item_form.update(content_type: Cocina::Models::ObjectType.media, perform_speech_to_text: true,
                                perform_ocr: true, ocr_languages: ['English'])
    end

    it 'keeps speech to text and clears the OCR settings' do
      expect(contents_item_form).to be_valid
      expect(contents_item_form).to have_attributes(perform_speech_to_text: true, perform_ocr: false,
                                                    ocr_languages: [])
    end
  end

  context 'when changing to media and speech to text is not enabled' do
    before do
      allow(Settings.feature_flags).to receive(:speech_to_text_workflow).and_return(false)
      contents_item_form.update(content_type: Cocina::Models::ObjectType.media, perform_speech_to_text: true)
    end

    it 'clears speech to text' do
      expect(contents_item_form).to be_valid
      expect(contents_item_form.perform_speech_to_text).to be false
    end
  end

  context 'when requesting speech to text for a content type that speech to text cannot run on' do
    before { contents_item_form.update(perform_speech_to_text: true) }

    it 'clears speech to text' do
      expect(contents_item_form).to be_valid
      expect(contents_item_form.perform_speech_to_text).to be false
    end
  end

  context 'with an invalid viewing direction' do
    before do
      contents_item_form.update(viewing_direction: 'upside-down')
    end

    it 'is not valid' do
      expect(contents_item_form).not_to be_valid
      expect(contents_item_form.errors[:viewing_direction]).to be_present
    end
  end

  context 'with content whose every page already has text not generated by SDR' do
    let(:cocina_object) do
      build(:dro_with_metadata, type: Cocina::Models::ObjectType.book).new(access: { view: 'world', download: 'world' })
    end
    let(:content) { create(:content, druid: cocina_object.externalIdentifier, lock: cocina_object.lock) }

    before do
      page = create(:content_file_set, content:, file_set_type: 'page')
      create(:content_file, content_file_set: page,
                            content_file_binary: create(:content_file_binary, content:, filepath: 'page1.tif',
                                                                              mime_type: 'image/tiff'))
      create(:content_file, content_file_set: page, position: 2,
                            content_file_binary: create(:content_file_binary, content:, filepath: 'page1.xml',
                                                                              mime_type: 'application/xml'))
      contents_item_form.content = content
    end

    it 'is not valid when depositing with OCR' do
      contents_item_form.update(perform_ocr: true, ocr_languages: ['English'])

      expect(contents_item_form.valid?(:deposit)).to be false
      expect(contents_item_form.errors[:content]).to eq(['Content errors must be fixed.'])
    end

    it 'is valid when depositing without OCR' do
      expect(contents_item_form.valid?(:deposit)).to be true
    end
  end

  context 'with content that is invalid for the content type' do
    # A dark object's content errors are only warnings.
    let(:cocina_object) do
      build(:dro_with_metadata, type: Cocina::Models::ObjectType.book).new(access: { view: 'world', download: 'world' })
    end
    let(:content) { create(:content, druid: cocina_object.externalIdentifier, lock: cocina_object.lock) }

    before do
      # Published files in a file resource are an error for a book.
      create(:content_file, content_file_set: create(:content_file_set, content:, file_set_type: 'file'),
                            publish: true)
      contents_item_form.content = content
    end

    it 'is not valid when depositing' do
      expect(contents_item_form.valid?(:deposit)).to be false
      expect(contents_item_form.errors[:content]).to eq(['Content errors must be fixed.'])
    end

    it 'is valid when not depositing' do
      expect(contents_item_form).to be_valid
    end

    it 'is valid when depositing as a content type for which the content is valid' do
      contents_item_form.update(content_type: Cocina::Models::ObjectType.object)

      expect(contents_item_form.valid?(:deposit)).to be true
    end

    it 'is valid when depositing with access for which the content errors are only warnings' do
      contents_item_form.update(access_view: 'dark', access_download: 'none')

      expect(contents_item_form.valid?(:deposit)).to be true
    end

    it 'does not validate the content when the access is invalid' do
      contents_item_form.update(access_view: 'dark', access_download: 'world')

      expect(contents_item_form.valid?(:deposit)).to be false
      expect(contents_item_form.errors[:access]).to be_present
      expect(contents_item_form.errors[:content]).to be_empty
    end

    it 'is not changed by setting the content' do
      expect(contents_item_form).not_to be_changed
    end
  end

  context 'with a published file when the object is already dark' do
    let(:cocina_object) do
      build(:dro_with_metadata, type: Cocina::Models::ObjectType.book).new(access: { view: 'dark', download: 'none' })
    end
    let(:content) { create(:content, druid: cocina_object.externalIdentifier, lock: cocina_object.lock) }

    before do
      create(:content_file, content_file_set: create(:content_file_set, content:, file_set_type: 'page'),
                            view: 'dark', download: 'none', publish: true)
      contents_item_form.content = content
    end

    it 'is not valid when depositing' do
      expect(contents_item_form.valid?(:deposit)).to be false
      expect(contents_item_form.errors[:content]).to eq(['Content errors must be fixed.'])
    end
  end

  describe 'version description' do
    context 'when the initial version' do
      it 'is not required' do
        expect(contents_item_form).to be_initial_version
        expect(contents_item_form).to be_valid
      end
    end

    context 'when not the initial version' do
      let(:version_service) do
        version_service_double(open?: false, version: 1, version_description: 'Initial version')
      end

      it 'is required' do
        expect(contents_item_form).not_to be_initial_version
        expect(contents_item_form).not_to be_valid
        expect(contents_item_form.errors[:version_description]).to include("can't be blank")
      end
    end
  end

  describe '#prefill_text_extraction_settings' do
    before do
      content = create(:content, perform_ocr: true, ocr_languages: ['English'], perform_speech_to_text: true)
      contents_item_form.prefill_text_extraction_settings(content)
    end

    it 'prefills the text extraction settings saved with the content without changing the form' do
      expect(contents_item_form).to have_attributes(perform_ocr: true, ocr_languages: ['English'],
                                                    perform_speech_to_text: true)
      expect(contents_item_form).not_to be_changed
    end
  end

  describe 'file access' do
    let(:content) { create(:content, :mutable, druid: cocina_object.externalIdentifier, lock: cocina_object.lock) }
    let!(:content_file) { create(:content_file, content_file_set: create(:content_file_set, content:)) }

    before do
      allow(Sdr::Repository).to receive(:update) { |cocina_object:, **| cocina_object.new(lock: 'updated-lock') }
      contents_item_form.content = content
    end

    context 'when the access changed' do
      before { contents_item_form.update(access_view: 'stanford', access_download: 'stanford') }

      it 'applies it to the content files, so that staging saves it' do
        contents_item_form.save!(user_name: 'jlittman')

        expect(content_file.reload).to have_attributes(view: 'stanford', download: 'stanford', shelve: true)
      end
    end

    context 'when the access changed without overwriting file access' do
      before do
        contents_item_form.update(access_view: 'stanford', access_download: 'stanford',
                                  overwrite_file_access: false)
      end

      it 'does not change the content files' do
        contents_item_form.save!(user_name: 'jlittman')

        expect(content_file.reload).to have_attributes(view: 'world', download: 'world')
      end
    end

    context 'when changed to citation-only' do
      before { contents_item_form.update(access_view: 'citation-only', access_download: 'none') }

      it 'makes the content files dark, without unshelving them' do
        contents_item_form.save!(user_name: 'jlittman')

        expect(content_file.reload).to have_attributes(view: 'dark', download: 'none', shelve: true, publish: true)
      end
    end
  end

  describe 'file shelve' do
    let(:cocina_object) do
      build(:dro_with_metadata, type: Cocina::Models::ObjectType.webarchive_binary)
        .new(access: { view: 'world', download: 'world' })
    end
    let(:content) { create(:content, :mutable, druid: cocina_object.externalIdentifier, lock: cocina_object.lock) }
    let!(:content_file) do
      create(:content_file, content_file_set: create(:content_file_set, content:),
                            view: 'world', download: 'world', publish: false, preserve: true, shelve: true)
    end

    before do
      allow(Sdr::Repository).to receive(:update) { |cocina_object:, **| cocina_object.new(lock: 'updated-lock') }
      contents_item_form.content = content
    end

    context 'when changed from webarchive-binary to another content type' do
      before { contents_item_form.update(content_type: Cocina::Models::ObjectType.object) }

      it 'sets the content files to shelve as they publish, so that staging saves it' do
        contents_item_form.save!(user_name: 'jlittman')

        expect(content_file.reload).to have_attributes(publish: false, preserve: true, shelve: false)
      end
    end

    context 'when the content type stays webarchive-binary' do
      before { contents_item_form.update(version_description: 'Changed') }

      it 'keeps the content files shelved' do
        contents_item_form.save!(user_name: 'jlittman')

        expect(content_file.reload).to have_attributes(publish: false, shelve: true)
      end
    end

    context 'when webarchive-binary was selected while managing files and then another content type is saved' do
      let(:cocina_object) do
        build(:dro_with_metadata, type: Cocina::Models::ObjectType.object)
          .new(access: { view: 'world', download: 'world' })
      end

      before do
        content.update!(content_type: Cocina::Models::ObjectType.webarchive_binary)
        contents_item_form.update(content_type: Cocina::Models::ObjectType.object, version_description: 'Changed')
      end

      it 'sets the content files to shelve as they publish' do
        contents_item_form.save!(user_name: 'jlittman')

        expect(content_file.reload).to have_attributes(publish: false, shelve: false)
      end
    end

    context 'when made dark' do
      before { contents_item_form.update(access_view: 'dark', access_download: 'none') }

      it 'unshelves the content files' do
        contents_item_form.save!(user_name: 'jlittman')

        expect(content_file.reload).to have_attributes(view: 'dark', publish: false, preserve: true, shelve: false)
      end
    end
  end

  describe '#save!' do
    let(:user_name) { 'jlittman' }
    let(:version_service) do
      version_service_double(open?: open, version:, version_description: 'Added files')
    end
    let(:version) { 2 }
    let(:opened_cocina_object) { cocina_object.new(version: 2, lock: 'opened-lock') }

    before do
      allow(Sdr::VersionService).to receive(:open).and_return(opened_cocina_object)
      allow(Sdr::Repository).to receive(:update)
    end

    context 'when the version is closed and there are no changes' do
      let(:open) { false }
      let(:content) { create(:content, druid: cocina_object.externalIdentifier, lock: cocina_object.lock) }

      before do
        contents_item_form.update(version_description: 'Added more files')
        contents_item_form.content = content
      end

      it 'opens a new version without saving and rebases the content onto it' do
        contents_item_form.save!(user_name:)

        expect(Sdr::VersionService).to have_received(:open)
          .with(druid: cocina_object.externalIdentifier, description: 'Added more files', opening_user_name: user_name)
        expect(contents_item_form.previous_cocina_object).to eq(opened_cocina_object)
        expect(Sdr::Repository).not_to have_received(:update)
        expect(content.reload.lock).to eq('opened-lock')
      end

      it 'returns the content to the first step, clearing the item details' do
        content.update!(step: 'deposit', content_type: Cocina::Models::ObjectType.image)

        contents_item_form.save!(user_name:)

        expect(content.reload).to have_attributes(step: 'details', content_type: nil)
      end
    end

    context 'when saving fails after opening a version' do
      let(:open) { false }
      let(:content) { create(:content, druid: cocina_object.externalIdentifier, lock: cocina_object.lock) }

      before do
        allow(Sdr::Repository).to receive(:update).and_raise(Sdr::Repository::Error, 'Update failed')
        contents_item_form.update(version_description: 'Changed type', content_type: Cocina::Models::ObjectType.image)
        contents_item_form.content = content
      end

      it 'rebases the content onto the opened version, keeping its step' do
        content.update!(step: 'deposit')

        expect { contents_item_form.save!(user_name:) }.to raise_error(Sdr::Repository::Error)
        expect(content.reload).to have_attributes(lock: 'opened-lock', step: 'deposit')
      end
    end

    context 'when the initial version' do
      let(:open) { true }
      let(:version) { 1 }

      it 'does not update the version description' do
        contents_item_form.save!(user_name:)

        expect(version_service).not_to have_received(:update_description)
        expect(Sdr::VersionService).not_to have_received(:open)
      end
    end

    context 'when only the OCR settings changed' do
      let(:open) { true }
      let(:version) { 1 }
      let(:content) { create(:content, druid: cocina_object.externalIdentifier, lock: cocina_object.lock) }

      before do
        contents_item_form.update(perform_ocr: true, ocr_languages: ['English'])
        contents_item_form.content = content
      end

      it 'saves the OCR settings with the content without updating the cocina object' do
        contents_item_form.save!(user_name:)

        expect(Sdr::Repository).not_to have_received(:update)
        expect(content.reload).to have_attributes(perform_ocr: true, ocr_languages: ['English'])
      end
    end

    context 'when speech to text is requested for media' do
      let(:open) { true }
      let(:version) { 1 }
      let(:content) { create(:content, druid: cocina_object.externalIdentifier, lock: cocina_object.lock) }
      let(:cocina_object) { build(:dro_with_metadata, type: Cocina::Models::ObjectType.media) }

      before do
        contents_item_form.update(perform_speech_to_text: true)
        contents_item_form.content = content
      end

      it 'saves speech to text with the content without updating the cocina object' do
        contents_item_form.save!(user_name:)

        expect(Sdr::Repository).not_to have_received(:update)
        expect(content.reload.perform_speech_to_text).to be true
      end
    end

    context 'when OCR is no longer requested' do
      let(:open) { true }
      let(:version) { 1 }
      let(:content) do
        create(:content, druid: cocina_object.externalIdentifier, lock: cocina_object.lock, perform_ocr: true,
                         ocr_languages: ['English'])
      end

      before do
        contents_item_form.update(perform_ocr: false, ocr_languages: ['English'])
        contents_item_form.content = content
      end

      it 'clears the OCR settings saved with the content' do
        contents_item_form.save!(user_name:)

        expect(content.reload).to have_attributes(perform_ocr: false, ocr_languages: [])
      end
    end

    context 'when the version description is missing' do
      let(:open) { false }
      let(:content) { create(:content, druid: cocina_object.externalIdentifier, lock: cocina_object.lock) }

      before do
        contents_item_form.update(perform_ocr: true, ocr_languages: ['English'])
        contents_item_form.content = content
      end

      it 'raises without opening a version or changing the content' do
        expect { contents_item_form.save!(user_name:) }.to raise_error(ActiveModel::ValidationError)
        expect(Sdr::VersionService).not_to have_received(:open)
        expect(content.reload).to have_attributes(lock: cocina_object.lock, perform_ocr: false)
      end
    end
  end
end
