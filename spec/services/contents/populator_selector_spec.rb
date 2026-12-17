# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Contents::PopulatorSelector do
  subject(:result) { described_class.call(content:, cocina_object:) }

  let(:content) { create(:content, druid: 'druid:bc123df4567') }
  let(:cocina_object) do
    instance_double(Cocina::Models::DROWithMetadata, type: cocina_type, access: cocina_access)
  end
  let(:cocina_type) { Cocina::Models::ObjectType.book }
  let(:cocina_access) { instance_double(Cocina::Models::DROAccess, view: 'world') }

  before do
    create(:content_file_binary, content:, filepath: 'page_0001.tif', mime_type: 'image/tiff')
  end

  context 'when the content type has no populator of its own' do
    let(:cocina_type) { Cocina::Models::ObjectType.webarchive_seed }

    it 'selects the fallback populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::FileSetPerFile,
                                        actual_populator: Contents::Populators::FileSetPerFile,
                                        reasons: [])
    end
  end

  context 'when the content type is book and the book populator can be used' do
    it 'selects the book populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Book,
                                        actual_populator: Contents::Populators::Book,
                                        reasons: [],
                                        fallback_to_default_model?: false)
    end
  end

  context 'when the content type is image and the image populator can be used' do
    let(:cocina_type) { Cocina::Models::ObjectType.image }

    it 'selects the image populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Image,
                                        actual_populator: Contents::Populators::Image,
                                        reasons: [])
    end
  end

  context 'when the content type is map and the image populator can be used' do
    let(:cocina_type) { Cocina::Models::ObjectType.map }

    it 'selects the image populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Image,
                                        actual_populator: Contents::Populators::Image,
                                        reasons: [])
    end
  end

  context 'when the content type is image and the image populator cannot be used' do
    let(:cocina_type) { Cocina::Models::ObjectType.image }

    before do
      create(:content_file_binary, content:, filepath: 'folder/image_0002.tif', mime_type: 'image/tiff')
    end

    it 'falls back to the file set per file populator' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Image,
                                        actual_populator: Contents::Populators::FileSetPerFile,
                                        reasons: [:hierarchical_filepaths],
                                        fallback_to_default_model?: true)
    end
  end

  context 'when the content type is agreement' do
    let(:cocina_type) { Cocina::Models::ObjectType.agreement }

    it 'selects the agreement populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Agreement,
                                        actual_populator: Contents::Populators::Agreement,
                                        reasons: [])
    end
  end

  context 'when the content type is geo' do
    let(:cocina_type) { Cocina::Models::ObjectType.geo }

    it 'selects the geo populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Geo,
                                        actual_populator: Contents::Populators::Geo,
                                        reasons: [])
    end
  end

  context 'when the content type is object' do
    let(:cocina_type) { Cocina::Models::ObjectType.object }

    it 'selects the object type populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::ObjectType,
                                        actual_populator: Contents::Populators::ObjectType,
                                        reasons: [])
    end
  end

  context 'when the content type is webarchive-binary' do
    let(:cocina_type) { Cocina::Models::ObjectType.webarchive_binary }

    it 'selects the webarchive-binary populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::WebarchiveBinary,
                                        actual_populator: Contents::Populators::WebarchiveBinary,
                                        reasons: [])
    end
  end

  context 'when a selected content type is provided' do
    subject(:result) { described_class.call(content:, cocina_object:, content_type: Cocina::Models::ObjectType.book) }

    let(:cocina_type) { Cocina::Models::ObjectType.image }

    it 'selects the populator for the selected content type' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Book,
                                        actual_populator: Contents::Populators::Book)
    end
  end

  context 'when a blank selected content type is provided' do
    subject(:result) { described_class.call(content:, cocina_object:, content_type: '') }

    let(:cocina_type) { Cocina::Models::ObjectType.image }

    it 'selects the populator for the content type of the cocina object' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Image,
                                        actual_populator: Contents::Populators::Image)
    end
  end

  context 'when the content type is document and there is a PDF' do
    let(:cocina_type) { Cocina::Models::ObjectType.document }

    before do
      create(:content_file_binary, content:, filepath: 'report.pdf', mime_type: 'application/pdf')
    end

    it 'selects the document populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Document,
                                        actual_populator: Contents::Populators::Document,
                                        reasons: [])
    end
  end

  context 'when the content type is document and there are no PDFs' do
    let(:cocina_type) { Cocina::Models::ObjectType.document }

    it 'falls back to the file set per file populator' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Document,
                                        actual_populator: Contents::Populators::FileSetPerFile,
                                        reasons: [:no_pdfs])
    end
  end

  context 'when the content type is media and there is an audio file' do
    let(:cocina_type) { Cocina::Models::ObjectType.media }

    before do
      create(:content_file_binary, content:, filepath: 'audio.m4a', mime_type: 'audio/mp4')
    end

    it 'selects the media populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Media,
                                        actual_populator: Contents::Populators::Media,
                                        reasons: [])
    end
  end

  context 'when the content type is media and there are no audio or video files' do
    let(:cocina_type) { Cocina::Models::ObjectType.media }

    it 'falls back to the file set per file populator' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Media,
                                        actual_populator: Contents::Populators::FileSetPerFile,
                                        reasons: [:no_media])
    end
  end

  context 'when the content type is 3d and there is a model' do
    let(:cocina_type) { Cocina::Models::ObjectType.three_dimensional }

    before do
      create(:content_file_binary, content:, filepath: 'model.glb', mime_type: 'model/gltf-binary')
    end

    it 'selects the 3d populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::ThreeDimensional,
                                        actual_populator: Contents::Populators::ThreeDimensional,
                                        reasons: [])
    end
  end

  context 'when the content type is 3d and there are no models' do
    let(:cocina_type) { Cocina::Models::ObjectType.three_dimensional }

    it 'falls back to the file set per file populator' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::ThreeDimensional,
                                        actual_populator: Contents::Populators::FileSetPerFile,
                                        reasons: [:no_models])
    end
  end

  context 'when the object is dark' do
    let(:cocina_access) { instance_double(Cocina::Models::DROAccess, view: 'dark') }

    it 'selects the book populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Book,
                                        actual_populator: Contents::Populators::Book,
                                        reasons: [])
    end
  end

  context 'when the files are organized into folders' do
    before do
      create(:content_file_binary, content:, filepath: 'folder/page_0002.tif', mime_type: 'image/tiff')
    end

    it 'falls back to the file set per file populator' do
      expect(result).to have_attributes(actual_populator: Contents::Populators::FileSetPerFile,
                                        reasons: [:hierarchical_filepaths])
    end
  end

  context 'when the content type is document and the files are organized into folders' do
    let(:cocina_type) { Cocina::Models::ObjectType.document }

    before do
      create(:content_file_binary, content:, filepath: 'folder/report.pdf', mime_type: 'application/pdf')
    end

    it 'falls back to the file set per file populator' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::Document,
                                        actual_populator: Contents::Populators::FileSetPerFile,
                                        reasons: [:hierarchical_filepaths])
    end
  end

  context 'when the content type is file and the files are organized into folders' do
    let(:cocina_type) { Cocina::Models::ObjectType.object }

    before do
      create(:content_file_binary, content:, filepath: 'folder/report.pdf', mime_type: 'application/pdf')
    end

    it 'selects the file populator without reasons' do
      expect(result).to have_attributes(populator_for_content_type: Contents::Populators::ObjectType,
                                        actual_populator: Contents::Populators::ObjectType,
                                        reasons: [])
    end
  end

  context 'when there are no images' do
    let(:content) { create(:content, druid: 'druid:bd456fg7890') }

    before do
      content.content_file_binaries.destroy_all
      create(:content_file_binary, content:, filepath: 'notes.pdf', mime_type: 'application/pdf')
    end

    it 'falls back to the file set per file populator' do
      expect(result).to have_attributes(actual_populator: Contents::Populators::FileSetPerFile,
                                        reasons: [:no_images])
    end
  end

  context 'when more than one reason applies' do
    before do
      content.content_file_binaries.destroy_all
      create(:content_file_binary, content:, filepath: 'folder/notes.pdf', mime_type: 'application/pdf')
    end

    it 'provides all of the reasons in order' do
      expect(result).to have_attributes(actual_populator: Contents::Populators::FileSetPerFile,
                                        reasons: %i[hierarchical_filepaths no_images])
    end
  end

  context 'when a binary does not have a mime type' do
    let(:content_file_binary) { create(:content_file_binary, content:, filepath: 'page_0002.tif', mime_type: nil) }

    before do
      allow(Contents::Analyzer).to receive(:call) do |content_file_binary:, **|
        content_file_binary.update!(mime_type: 'image/tiff')
      end
      content_file_binary
    end

    it 'populates the mime type before selecting' do
      expect(result.actual_populator).to eq(Contents::Populators::Book)
      expect(Contents::Analyzer).to have_received(:call).with(content_file_binary:, mime_type_only: true)
    end
  end

  describe '#numbered_labels?' do
    {
      Cocina::Models::ObjectType.book => true,
      Cocina::Models::ObjectType.image => true,
      Cocina::Models::ObjectType.map => true,
      Cocina::Models::ObjectType.document => true,
      Cocina::Models::ObjectType.media => true,
      Cocina::Models::ObjectType.three_dimensional => true,
      Cocina::Models::ObjectType.object => false,
      Cocina::Models::ObjectType.geo => false,
      Cocina::Models::ObjectType.agreement => false,
      Cocina::Models::ObjectType.webarchive_seed => false,
      Cocina::Models::ObjectType.webarchive_binary => false
    }.each do |type, expected|
      context "when the content type is #{type}" do
        let(:cocina_type) { type }

        it "is #{expected}" do
          expect(result.numbered_labels?).to be expected
        end
      end
    end
  end
end
