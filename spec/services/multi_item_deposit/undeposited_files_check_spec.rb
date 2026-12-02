# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::UndepositedFilesCheck do
  subject(:warning_key) { described_class.call(cocina_object:, version:) }

  let(:druid) { 'druid:bc123df4567' }
  let(:version) { 3 }
  let(:cocina_object) { build_cocina_object(version: 3, file_sets: [file_set(version: 3, label: 'Page 1')]) }
  let(:last_deposited_cocina_object) do
    build_cocina_object(version: 2, file_sets: [file_set(version: 2, label: 'Page 1')])
  end
  let(:inventory) do
    [Dor::Services::Client::ObjectVersion::Version.new(versionId: 1, message: 'Initial version', cocina: false),
     Dor::Services::Client::ObjectVersion::Version.new(versionId: 2, message: 'Second version', cocina: true),
     Dor::Services::Client::ObjectVersion::Version.new(versionId: 3, message: 'Draft', cocina: true)]
  end

  def build_cocina_object(version:, file_sets:, member_of: [])
    build(:dro_with_metadata, id: druid, version:)
      .new(access: { view: 'world', download: 'world' }, structural: { contains: file_sets, isMemberOf: member_of })
  end

  def file_set(version:, label:)
    {
      type: Cocina::Models::FileSetType.page,
      externalIdentifier: "#{druid}_page1",
      label:,
      version:,
      structural: {
        contains: [{ type: Cocina::Models::ObjectType.file, externalIdentifier: "#{druid}_page1.tif",
                     label: 'page1.tif', filename: 'page1.tif', version:, hasMimeType: 'image/tiff',
                     access: { view: 'world', download: 'world' },
                     administrative: { publish: true, sdrPreserve: true, shelve: true } }]
      }
    }
  end

  before do
    allow(Sdr::VersionService).to receive(:inventory).and_return(inventory)
    allow(Sdr::Repository).to receive(:find_version).and_return(last_deposited_cocina_object)
  end

  context 'when the Draft has the files of the last deposited version' do
    let(:cocina_object) do
      build_cocina_object(version: 3, file_sets: [file_set(version: 3, label: 'Page 1')],
                          member_of: ['druid:hv992ry2431'])
    end

    it 'returns no warning, ignoring versions and collections' do
      expect(warning_key).to be_nil
      expect(Sdr::VersionService).to have_received(:inventory).with(druid:)
      expect(Sdr::Repository).to have_received(:find_version).with(druid:, version: 2)
    end
  end

  context 'when the Draft has file changes' do
    let(:cocina_object) { build_cocina_object(version: 3, file_sets: [file_set(version: 3, label: 'Relabeled')]) }

    it 'returns the Draft warning' do
      expect(warning_key).to eq(:draft_file_changes)
    end
  end

  context 'when the last deposited version is legacy' do
    let(:version) { 2 }

    it 'returns the not comparable warning without reading the version' do
      expect(warning_key).to eq(:draft_files_not_comparable)
      expect(Sdr::Repository).not_to have_received(:find_version)
    end
  end

  context 'when the last deposited version is no longer valid' do
    let(:last_deposited_cocina_object) { Sdr::Repository::InvalidCocina.new(cocina_hash: { externalIdentifier: druid }) }

    it 'returns the not comparable warning' do
      expect(warning_key).to eq(:draft_files_not_comparable)
    end
  end

  context 'when retrieving the last deposited version fails' do
    let(:error) { Sdr::Repository::Error.new('Retrieving version failed') }

    before do
      allow(Sdr::Repository).to receive(:find_version).and_raise(error)
      allow(Honeybadger).to receive(:notify)
    end

    it 'returns the not comparable warning and notifies Honeybadger' do
      expect(warning_key).to eq(:draft_files_not_comparable)
      expect(Honeybadger).to have_received(:notify).with(error)
    end
  end

  context 'when retrieving the versions fails' do
    let(:error) { Sdr::VersionService::Error.new('Retrieving versions failed') }

    before do
      allow(Sdr::VersionService).to receive(:inventory).and_raise(error)
      allow(Honeybadger).to receive(:notify)
    end

    it 'returns the not comparable warning and notifies Honeybadger' do
      expect(warning_key).to eq(:draft_files_not_comparable)
      expect(Honeybadger).to have_received(:notify).with(error)
    end
  end

  context 'when the first version has files' do
    let(:version) { 1 }

    it 'returns the first version warning without reading versions' do
      expect(warning_key).to eq(:first_version_files)
      expect(Sdr::VersionService).not_to have_received(:inventory)
    end
  end

  context 'when the first version has no files' do
    let(:version) { 1 }
    let(:cocina_object) { build_cocina_object(version: 1, file_sets: []) }

    it 'returns no warning' do
      expect(warning_key).to be_nil
    end
  end
end
