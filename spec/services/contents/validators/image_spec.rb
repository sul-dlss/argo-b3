# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Contents::Validators::Image do
  subject(:result) { described_class.call(content:, dark:) }

  let(:content) { create(:content, druid: 'druid:bc123df4567') }
  let(:dark) { false }

  # @param [Array<Array>] files the filepath, mime type, and publish flag of each file
  def create_resource(file_set_type:, files:, label: '')
    position = content.content_file_sets.count + 1
    content_file_set = create(:content_file_set, content:, file_set_type:, label:, position:)
    files.each.with_index(1) do |(filepath, mime_type, publish), file_position|
      content_file_binary = create(:content_file_binary, content:, filepath:, mime_type:)
      create(:content_file, content_file_set:, content_file_binary:, position: file_position, label: filepath,
                            publish:, shelve: publish)
    end
  end

  context 'when the images are valid' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1',
                      files: [['image1.tif', 'image/tiff', false],
                              ['image1.jp2', 'image/jp2', true],
                              ['image1.xml', 'application/xml', true],
                              ['image1.txt', 'text/plain', true],
                              ['image1.html', 'text/html', true],
                              ['image1.pdf', 'application/pdf', true],
                              ['image1.json', 'application/json', true]])
      create_resource(file_set_type: 'object', label: 'Object 1', files: [['notes.pdf', 'application/pdf', true]])
      create_resource(file_set_type: 'file', label: 'File 1', files: [['data.zip', 'application/zip', false]])
    end

    it 'has no errors or warnings' do
      expect(result).to have_attributes(errors: [], warnings: [])
    end
  end

  context 'when an image has more than one published JP2' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1',
                      files: [['image1.jp2', 'image/jp2', true], ['image1a.jp2', 'image/jp2', true]])
    end

    it 'has an error' do
      expect(result.errors).to eq(['Resource 1 (Image 1) has more than one published JP2 file.'])
    end
  end

  context 'when an image has more than one JP2 but only one is published' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1',
                      files: [['image1.jp2', 'image/jp2', true], ['image1a.jp2', 'image/jp2', false]])
    end

    it 'has no errors' do
      expect(result.errors).to eq([])
    end
  end

  context 'when an image has more than one unpublished TIFF, PNG, or JPEG' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1',
                      files: [['image1.tif', 'image/tiff', false], ['image1.png', 'image/png', false]])
    end

    it 'has a warning but no errors' do
      expect(result.errors).to eq([])
      expect(result.warnings).to eq(['Resource 1 (Image 1) has more than one TIFF, PNG, or JPEG file.'])
    end
  end

  context 'when an image publishes other files alongside one published JP2' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1',
                      files: [['image1.jp2', 'image/jp2', true],
                              ['image1.tif', 'image/tiff', true],
                              ['image1.dat', nil, true]])
    end

    it 'has no errors' do
      expect(result.errors).to eq([])
    end
  end

  context 'when an image has published files but no published JP2 or TIFF, PNG, or JPEG' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1',
                      files: [['image1.jp2', 'image/jp2', false], ['image1.txt', 'text/plain', true]])
    end

    it 'has errors' do
      expect(result.errors).to eq(['Resource 1 (Image 1) has published files but no published JP2 file ' \
                                   'or TIFF, PNG, or JPEG file.',
                                   'The item includes published files but no image resource has a published JP2 ' \
                                   'or a TIFF, PNG, or JPEG file.'])
    end
  end

  context 'when an image has published files and a TIFF but no published JP2' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1',
                      files: [['image1.tif', 'image/tiff', false], ['image1.txt', 'text/plain', true]])
    end

    it 'has no errors' do
      expect(result.errors).to eq([])
    end
  end

  context 'when a resource that is not an image or object has published files' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1', files: [['image1.jp2', 'image/jp2', true]])
      create_resource(file_set_type: 'page', label: 'Page 1', files: [['page_0001.jp2', 'image/jp2', true]])
    end

    it 'has an error' do
      expect(result.errors).to eq(['Resource 2 (Page 1) has published files but is not an image or object resource.'])
    end
  end

  context 'when a resource that is not an image or object has a blank label' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1', files: [['image1.jp2', 'image/jp2', true]])
      create_resource(file_set_type: 'file', label: '', files: [['data.json', 'application/json', true]])
    end

    it 'names the resource without a label' do
      expect(result.errors).to eq(['Resource 2 has published files but is not an image or object resource.'])
    end
  end

  context 'when dark' do
    let(:dark) { true }

    before do
      create_resource(file_set_type: 'image', label: 'Image 1',
                      files: [['image1.jp2', 'image/jp2', true], ['image1a.jp2', 'image/jp2', true]])
      create_resource(file_set_type: 'file', label: 'File 1', files: [['data.json', 'application/json', true]])
    end

    it 'has warnings instead of errors' do
      expect(result).to have_attributes(
        errors: [],
        warnings: ['Resource 1 (Image 1) has more than one published JP2 file.',
                   'Resource 2 (File 1) has published files but is not an image or object resource.']
      )
    end
  end

  context 'when the only image is an unpublished TIFF' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1', files: [['image1.tif', 'image/tiff', false]])
    end

    it 'has no warnings' do
      expect(result.warnings).to eq([])
    end
  end

  context 'when no image has a published JP2 or a TIFF, PNG, or JPEG' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1',
                      files: [['image1.jp2', 'image/jp2', false], ['image1.txt', 'text/plain', false]])
      create_resource(file_set_type: 'object', label: 'Object 1', files: [['image1.tif', 'image/tiff', false]])
    end

    it 'has a warning but no errors' do
      expect(result).to have_attributes(
        errors: [],
        warnings: ['No image resource has a published JP2 or a TIFF, PNG, or JPEG file.']
      )
    end
  end

  context 'when only an object resource has published files and no image has a published JP2 or a TIFF, PNG, or JPEG' do
    before do
      create_resource(file_set_type: 'image', label: 'Image 1', files: [['image1.jp2', 'image/jp2', false]])
      create_resource(file_set_type: 'object', label: 'Object 1', files: [['notes.pdf', 'application/pdf', true]])
    end

    it 'has an error but no warnings' do
      expect(result).to have_attributes(
        errors: ['The item includes published files but no image resource has a published JP2 ' \
                 'or a TIFF, PNG, or JPEG file.'],
        warnings: []
      )
    end
  end

  context 'when dark and no image has a published JP2 or a TIFF, PNG, or JPEG but a file is published' do
    let(:dark) { true }

    before do
      create_resource(file_set_type: 'object', label: 'Object 1', files: [['notes.pdf', 'application/pdf', true]])
    end

    it 'has a warning instead of an error' do
      expect(result).to have_attributes(
        errors: [],
        warnings: ['The item includes published files but no image resource has a published JP2 ' \
                   'or a TIFF, PNG, or JPEG file.']
      )
    end
  end

  context 'when there are no resources' do
    it 'has a warning' do
      expect(result.warnings).to eq(['No image resource has a published JP2 or a TIFF, PNG, or JPEG file.'])
    end
  end
end
