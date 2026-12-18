# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::DiscoveryForm do
  subject(:form) do
    described_class.new(manifest_source:, manifest_file:, manifest_csv:, manifest_filename:, file_location:,
                        mount_path:)
  end

  let(:file_location) { 'mount' }
  let(:mount_directory) { Dir.mktmpdir(nil, Rails.root.join('tmp')) }
  let(:mount_path) { mount_directory }
  let(:manifest_source) { 'upload' }
  let(:manifest_file) do
    Rack::Test::UploadedFile.new(csv_tempfile.path, 'text/csv', original_filename: "manifest-batch-3#{extension}")
  end
  let(:manifest_csv) { nil }
  let(:manifest_filename) { nil }
  let(:csv_tempfile) { Tempfile.new(['manifest', extension]).tap { |file| file.write(csv_string) && file.flush } }
  let(:extension) { '.csv' }
  let(:csv_string) { "druid,folder\nbc123df4567,folder1\n" }

  after do
    FileUtils.rm_rf(mount_directory)
  end

  context 'when the manifest is uploaded' do
    it 'normalizes the uploaded manifest and saves its filename' do
      expect(form).to be_valid
      expect(form.submitted_manifest_csv).to eq("druid,folder\ndruid:bc123df4567,folder1\n")
      expect(form.multi_item_deposit_action_attributes).to include(manifest_filename: 'manifest-batch-3.csv')
    end
  end

  context 'when the manifest was uploaded with an earlier submit' do
    let(:manifest_file) { nil }
    let(:manifest_csv) { "druid,folder\ndruid:cd234fg5678,folder2\n" }
    let(:manifest_filename) { 'manifest-batch-2.csv' }

    it 'uses the earlier manifest and its filename' do
      expect(form).to be_valid
      expect(form.submitted_manifest_csv).to eq("druid,folder\ndruid:cd234fg5678,folder2\n")
      expect(form.retainable_manifest_csv).to eq("druid,folder\ndruid:cd234fg5678,folder2\n")
      expect(form.retainable_manifest_filename).to eq('manifest-batch-2.csv')
    end
  end

  context 'when a manifest is uploaded to replace the earlier manifest' do
    let(:manifest_csv) { "druid,folder\ndruid:cd234fg5678,folder2\n" }
    let(:manifest_filename) { 'manifest-batch-2.csv' }

    it 'uses the new manifest and its filename' do
      expect(form).to be_valid
      expect(form.submitted_manifest_csv).to eq("druid,folder\ndruid:bc123df4567,folder1\n")
      expect(form.retainable_manifest_filename).to eq('manifest-batch-3.csv')
    end
  end

  context 'when the mount path has backslashes and surrounding spaces' do
    let(:mount_path) { "  #{mount_directory.tr('/', '\\\\')}  " }

    it 'turns them into forward slashes and strips the spaces' do
      expect(form).to be_valid
      expect(form.mount_path).to eq(mount_directory)
      expect(form.multi_item_deposit_action_attributes).to include(mount_path: mount_directory)
    end
  end

  context 'when the uploaded manifest is valid but the mount path is not' do
    let(:mount_path) { File.join(mount_directory, 'missing') }

    it 'retains the uploaded manifest and its filename' do
      expect(form).not_to be_valid
      expect(form.retainable_manifest_csv).to eq("druid,folder\ndruid:bc123df4567,folder1\n")
      expect(form.retainable_manifest_filename).to eq('manifest-batch-3.csv')
    end
  end

  context 'when the uploaded manifest is not valid' do
    let(:csv_string) { "druid,folder\nbc123df4567,../folder1\n" }

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:manifest_file]).to eq(['Folders outside the file location: ../folder1.'])
    end
  end

  context 'when the manifest is uploaded without a file' do
    let(:manifest_file) { nil }

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:manifest_file]).to eq(['Upload a manifest file.'])
    end
  end

  context 'when the uploaded manifest contains invalid UTF-8 bytes' do
    let(:csv_string) { "druid,folder\nbc123df4567,bad\xFF\n" }

    it 'adds the encoding error to the upload field and does not retain the manifest' do
      expect(form).not_to be_valid
      expect(form.errors[:manifest_file]).to eq(['CSV contains invalid UTF-8 bytes on line 2.'])
      expect(form.retainable_manifest_csv).to be_nil
    end
  end

  context 'when the uploaded file cannot be read' do
    let(:extension) { '.txt' }

    it 'is not valid and does not retain the manifest' do
      expect(form).not_to be_valid
      expect(form.errors[:manifest_file]).to eq(['Unsupported upload file type'])
      expect(form.retainable_manifest_csv).to be_nil
    end
  end

  context 'when the manifest is included with the files' do
    let(:manifest_source) { 'mount' }

    before do
      File.write(File.join(mount_directory, 'manifest.csv'), "druid,folder\ncd234fg5678,folder2\n")
    end

    it 'normalizes the manifest from the mount path' do
      expect(form).to be_valid
      expect(form.submitted_manifest_csv).to eq("druid,folder\ndruid:cd234fg5678,folder2\n")
      expect(form.retainable_manifest_csv).to be_nil
    end
  end

  context 'when the manifest is included with the files but is missing' do
    let(:manifest_source) { 'mount' }

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:manifest_source]).to eq(['manifest.csv not found in the file location'])
    end
  end

  context 'when the manifest included with the files is not valid' do
    let(:manifest_source) { 'mount' }

    before do
      File.write(File.join(mount_directory, 'manifest.csv'), "druid,filename\ncd234fg5678,file.tif\n")
    end

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:manifest_source]).to eq(['Required columns are druid and folder. Columns missing: folder.'])
    end
  end

  context 'when the manifest included with the files cannot be read' do
    let(:manifest_source) { 'mount' }

    before do
      File.write(File.join(mount_directory, 'manifest.csv'), "druid,folder\nbc123df4567,\"folder1\n")
    end

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:manifest_source]).to eq(['Unclosed quoted field in line 2.'])
    end
  end

  context 'when the manifest included with the files contains invalid UTF-8 bytes' do
    let(:manifest_source) { 'mount' }

    before do
      File.binwrite(File.join(mount_directory, 'manifest.csv'), "druid,folder\nbc123df4567,bad\xFF\n")
    end

    it 'adds the encoding error to the manifest source field' do
      expect(form).not_to be_valid
      expect(form.errors[:manifest_source]).to eq(['CSV contains invalid UTF-8 bytes on line 2.'])
    end
  end

  context 'when no manifest source is given' do
    subject(:form) { described_class.new }

    it 'defaults to uploading the manifest' do
      expect(form.manifest_source).to eq('upload')
    end
  end

  context 'when the manifest source is not supported' do
    let(:manifest_source) { 'other' }

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:manifest_source]).to be_present
    end
  end

  context 'when the files are on a mount without a mount path' do
    let(:mount_path) { ' ' }

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:mount_path]).to eq(["can't be blank"])
    end
  end

  context 'when the mount path does not exist' do
    let(:mount_path) { File.join(mount_directory, 'missing') }

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:mount_path]).to eq(['does not exist'])
    end
  end

  context 'when the mount path cannot be read' do
    let(:mount_path) { File.join(mount_directory, 'unreadable').tap { |path| Dir.mkdir(path, 0o000) } }

    after { File.chmod(0o755, mount_path) }

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:mount_path]).to eq(['Permission denied'])
    end
  end

  context 'when the mount path is outside the mount locations' do
    let(:mount_path) { Rails.root.join('app').to_s }

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:mount_path]).to eq(['must be within a mount location'])
    end
  end

  context 'when the file location is not supported' do
    let(:file_location) { 'other' }

    it 'is not valid' do
      expect(form).not_to be_valid
      expect(form.errors[:file_location]).to be_present
    end
  end

  context 'when the files are on Globus' do
    subject(:form) do
      described_class.new(manifest_source: 'mount', file_location: 'globus', mount_path: nil)
                     .tap { |form| form.multi_item_deposit_action = multi_item_deposit_action }
    end

    let(:multi_item_deposit_action) do
      build(:multi_item_deposit_action, globus_path: '/uploads/jdoe/2026-10-28-14-03-22-417')
    end
    let(:globus_local_path) { "#{Settings.globus.directory}/uploads/jdoe/2026-10-28-14-03-22-417" }

    before do
      FileUtils.mkdir_p(File.join(globus_local_path, 'folder1'))
      File.write(File.join(globus_local_path, 'manifest.csv'), csv_string)
    end

    after do
      FileUtils.rm_rf(Settings.globus.directory)
    end

    it 'reads the manifest from the Globus directory' do
      expect(form).to be_valid
      expect(form.multi_item_deposit_action_attributes)
        .to include(file_location: 'globus', mount_path: nil,
                    manifest_csv: "druid,folder\ndruid:bc123df4567,folder1\n", manifest_filename: nil)
    end

    context 'when the Globus link has not been created' do
      let(:multi_item_deposit_action) { build(:multi_item_deposit_action) }

      it 'is not valid' do
        expect(form).not_to be_valid
        expect(form.errors[:globus_path]).to eq(['Create a Globus link before discovering files.'])
        expect(form.errors[:manifest_source]).to be_empty
      end
    end

    context 'when the manifest is not in the Globus directory' do
      before do
        FileUtils.rm(File.join(globus_local_path, 'manifest.csv'))
      end

      it 'is not valid' do
        expect(form).not_to be_valid
        expect(form.errors[:manifest_source]).to eq(['manifest.csv not found in the file location'])
      end
    end
  end

  describe '#multi_item_deposit_action_attributes' do
    it 'includes the manifest source and normalized manifest' do
      expect(form.multi_item_deposit_action_attributes)
        .to eq(description: nil, file_location: 'mount', mount_path: mount_directory, manifest_source: 'upload',
               manifest_csv: "druid,folder\ndruid:bc123df4567,folder1\n", manifest_filename: 'manifest-batch-3.csv')
    end
  end

  describe '#unsaved_manifest_csv?' do
    let(:multi_item_deposit_action) do
      build(:multi_item_deposit_action, manifest_csv: saved_manifest_csv, manifest_filename: 'manifest-batch-3.csv')
    end

    context 'when the uploaded manifest is not saved' do
      let(:saved_manifest_csv) { "druid,folder\ndruid:cd234fg5678,folder2\n" }

      it 'is true' do
        expect(form.unsaved_manifest_csv?(multi_item_deposit_action)).to be true
      end
    end

    context 'when the uploaded manifest is saved' do
      let(:saved_manifest_csv) { "druid,folder\ndruid:bc123df4567,folder1\n" }

      it 'is false' do
        expect(form.unsaved_manifest_csv?(multi_item_deposit_action)).to be false
      end
    end

    context 'when the same manifest is uploaded with another filename' do
      let(:saved_manifest_csv) { "druid,folder\ndruid:bc123df4567,folder1\n" }
      let(:manifest_file) do
        Rack::Test::UploadedFile.new(csv_tempfile.path, 'text/csv', original_filename: 'manifest-batch-4.csv')
      end

      it 'is true' do
        expect(form.unsaved_manifest_csv?(multi_item_deposit_action)).to be true
      end
    end
  end

  describe '.from_model' do
    subject(:form) { described_class.from_model(multi_item_deposit_action) }

    let(:multi_item_deposit_action) do
      build(:multi_item_deposit_action, manifest_source: 'mount', manifest_csv: "druid,folder\n")
    end

    it 'has the saved manifest source and manifest' do
      expect(form).to have_attributes(manifest_source: 'mount', manifest_csv: "druid,folder\n")
    end
  end
end
