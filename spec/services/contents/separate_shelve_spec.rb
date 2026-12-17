# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Contents::SeparateShelve do
  subject(:separate_shelve) { described_class.new(previous_content_type:, content_type:) }

  let(:webarchive_binary) { Cocina::Models::ObjectType.webarchive_binary }
  let(:object) { Cocina::Models::ObjectType.object }

  describe '.content_type?' do
    it 'is true only for webarchive-binary' do
      expect(described_class.content_type?(webarchive_binary)).to be true
      expect(described_class.content_type?(object)).to be false
    end
  end

  describe '#apply?' do
    context 'when changed from webarchive-binary to another content type' do
      let(:previous_content_type) { webarchive_binary }
      let(:content_type) { object }

      it { expect(separate_shelve.apply?).to be true }
    end

    context 'when the content type stays webarchive-binary' do
      let(:previous_content_type) { webarchive_binary }
      let(:content_type) { webarchive_binary }

      it { expect(separate_shelve.apply?).to be false }
    end

    context 'when changed to webarchive-binary' do
      let(:previous_content_type) { object }
      let(:content_type) { webarchive_binary }

      it { expect(separate_shelve.apply?).to be false }
    end
  end

  describe '#apply_to_content!' do
    let(:previous_content_type) { webarchive_binary }
    let(:content_type) { object }
    let(:content) { create(:content) }
    let(:content_file_set) { create(:content_file_set, content:) }
    let!(:shelved_content_file) do
      create(:content_file, content_file_set:, publish: false, preserve: true, shelve: true,
                            content_file_binary: create(:content_file_binary, content:, filepath: 'a.warc'))
    end
    let!(:published_content_file) do
      create(:content_file, content_file_set:, publish: true, preserve: true, shelve: false,
                            content_file_binary: create(:content_file_binary, content:, filepath: 'b.warc'))
    end

    it 'sets each file to shelve as it publishes' do
      separate_shelve.apply_to_content!(content)

      expect(shelved_content_file.reload).to have_attributes(publish: false, shelve: false)
      expect(published_content_file.reload).to have_attributes(publish: true, shelve: true)
    end
  end
end
