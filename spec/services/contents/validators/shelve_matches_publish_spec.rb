# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Contents::Validators::ShelveMatchesPublish do
  subject(:result) { described_class.call(content:, dark: false) }

  let(:content) { create(:content, druid: 'druid:bc123df4567') }
  let(:content_file_set) { create(:content_file_set, content:, position: 2, file_set_type: 'page', label: 'Page 2') }
  let(:content_file_binary) { create(:content_file_binary, content:, filepath: 'page2.pdf') }
  let(:file_attributes) { {} }

  before do
    create(:content_file_set, content:, position: 1, file_set_type: 'page', label: 'Page 1')
    create(:content_file, content_file_set:, content_file_binary:, publish: true, shelve: true, preserve: true,
                          **file_attributes)
  end

  context 'when publish and shelve match' do
    it 'has no errors or warnings' do
      expect(result).to have_attributes(errors: [], warnings: [])
    end
  end

  context 'when a file is published but not shelved' do
    let(:file_attributes) { { shelve: false } }

    it 'has an error' do
      expect(result.errors).to eq(['Resource 2 (Page 2) file page2.pdf must have the same publish and shelve settings'])
    end
  end

  context 'when a file is shelved but not published' do
    let(:file_attributes) { { publish: false } }

    it 'has an error' do
      expect(result.errors).to eq(['Resource 2 (Page 2) file page2.pdf must have the same publish and shelve settings'])
    end
  end
end
