# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Contents::Populators::WebarchiveBinary do
  let(:content) { create(:content, druid: 'druid:bc123df4567') }
  let(:cocina_object) do
    build(:dro_with_metadata, id: content.druid, type: Cocina::Models::ObjectType.webarchive_binary)
      .new(access: { view: 'world', download: 'world' })
  end
  let!(:content_file_binary) do
    create(:content_file_binary, content:, filepath: 'archive.warc', mime_type: 'application/warc')
  end

  describe '.label' do
    it 'returns the label' do
      expect(described_class.label).to eq 'Webarchive-binary (one resource per file)'
    end
  end

  describe '.structure' do
    subject(:structure) { described_class.structure(content:, cocina_object:) }

    it 'creates a file file set per binary, with the file preserved and shelved but not published' do
      structure

      content_file_set = content.content_file_sets.sole
      expect(content_file_set).to have_attributes(file_set_type: 'file', label: '')
      expect(content_file_set.content_files.sole)
        .to have_attributes(content_file_binary:, preserve: true, shelve: true, publish: false,
                            view: 'world', download: 'world')
    end

    context 'when a file is published for its mime type' do
      let!(:content_file_binary) do
        create(:content_file_binary, content:, filepath: 'report.pdf', mime_type: 'application/pdf')
      end

      it 'is not published' do
        structure

        expect(content.content_files.sole).to have_attributes(preserve: true, shelve: true, publish: false)
      end
    end

    context 'when the object is dark' do
      let(:cocina_object) do
        build(:dro_with_metadata, id: content.druid, type: Cocina::Models::ObjectType.webarchive_binary)
          .new(access: { view: 'dark', download: 'none' })
      end

      it 'creates files that are preserved only, since cocina requires the files of a dark object be unshelved' do
        structure

        expect(content.content_files.sole).to have_attributes(preserve: true, shelve: false, publish: false)
      end
    end
  end

  describe '.append' do
    subject(:append) { described_class.append(content:, cocina_object:) }

    let(:existing_content_file_set) { create(:content_file_set, content:, file_set_type: 'file') }
    let!(:unassociated_content_file_binary) do
      create(:content_file_binary, content:, filepath: 'archive2.warc', mime_type: 'application/warc')
    end

    before do
      create(:content_file, content_file_set: existing_content_file_set, content_file_binary:)
    end

    it 'adds a preserved and shelved file for the unassociated binary' do
      append

      expect(content.content_file_sets.last.content_files.sole)
        .to have_attributes(content_file_binary: unassociated_content_file_binary,
                            preserve: true, shelve: true, publish: false)
    end
  end
end
