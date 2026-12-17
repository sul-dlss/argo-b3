# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Content do
  let(:druid) { 'druid:bc123df4567' }

  describe '.mutable_for' do
    let(:cocina_object) { build(:dro_with_metadata, id: druid).new(lock: 'current-lock') }
    let!(:mutable_content) { create(:content, :mutable, druid:, lock: 'current-lock') }

    before do
      create(:content, druid:, lock: 'current-lock', immutable: true)
      create(:content, :mutable, druid:, lock: 'old-lock')
      create(:content, :mutable, druid: 'druid:dj123df4598', lock: 'current-lock')
      # Multi-Item Deposits' and the structural import's Contents are their own.
      create(:content, :multi_item_deposit, druid:, lock: 'current-lock')
      create(:content, :multi_item_deposit, druid:, lock: 'current-lock')
      create(:content, :mutable, druid:, lock: 'current-lock', purpose: 'structural_import')
    end

    it "returns manage files' mutable Content for the lock of the object" do
      expect(described_class.mutable_for(cocina_object)).to eq(mutable_content)
    end
  end

  describe 'uniqueness' do
    it "allows only one manage files' mutable Content and one immutable Content for a lock" do
      create(:content, :mutable, druid:)
      create(:content, druid:)

      expect { create(:content, :mutable, druid:) }.to raise_error(ActiveRecord::RecordNotUnique)
      expect { create(:content, druid:) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe '.take_over_failed_staging!' do
    let(:cocina_object) { build(:dro_with_metadata, id: druid).new(lock: 'current-lock') }
    let!(:failed_content) do
      create(:content, :multi_item_deposit, druid:, lock: 'current-lock', staging_state: 'staging_failed')
    end

    it "makes the Multi-Item Deposit's failed Content manage files', replacing manage files' Content" do
      manage_files_content = create(:content, :mutable, druid:, lock: 'current-lock')

      expect(described_class.take_over_failed_staging!(cocina_object)).to eq(failed_content)
      expect(failed_content.reload.purpose).to eq('manage_files')
      expect(described_class.exists?(manage_files_content.id)).to be false
      expect(described_class.mutable_for(cocina_object)).to eq(failed_content)
    end

    it "keeps manage files' Content while it is busy" do
      manage_files_content = create(:content, :mutable, druid:, lock: 'current-lock', structuring_state: 'structuring')

      expect(described_class.take_over_failed_staging!(cocina_object)).to be_nil
      expect(failed_content.reload.purpose).to eq('multi_item_deposit')
      expect(described_class.exists?(manage_files_content.id)).to be true
    end

    it "takes over only a failed staging for the object's current lock" do
      failed_content.update!(lock: 'old-lock')

      expect(described_class.take_over_failed_staging!(cocina_object)).to be_nil
      expect(failed_content.reload.purpose).to eq('multi_item_deposit')
    end
  end

  describe '.busy_for?' do
    it "is true when manage files' Content is busy or any Content for the object is staging" do
      expect(described_class.busy_for?(druid:, content: nil)).to be false
      expect(described_class.busy_for?(druid:, content: create(:content, :mutable, druid:))).to be false
      expect(described_class.busy_for?(druid:, content: build(:content, :mutable, druid:, mount_state: 'discovering')))
        .to be true

      create(:content, :multi_item_deposit, druid:, staging_state: 'staging')

      expect(described_class.busy_for?(druid:, content: nil)).to be true
    end
  end

  describe '.staging?' do
    let!(:content) { create(:content, :mutable, druid:) }

    it 'is true when any Content for the object, other than the one excepted, is staging' do
      expect(described_class.staging?(druid:)).to be false

      staging_content = create(:content, :multi_item_deposit, druid:, staging_state: 'staging')
      create(:content, :mutable, druid: 'druid:dj123df4598', staging_state: 'staging')

      expect(described_class.staging?(druid:)).to be true
      expect(described_class.staging?(druid:, except: staging_content)).to be false
      expect(described_class.staging?(druid:, except: content)).to be true
    end
  end

  describe 'staging state' do
    it 'can start staging again after failing staging' do
      content = create(:content, staging_state: 'staging_failed')

      content.staging_started!

      expect(content.reload.staging_state).to eq('staging')
    end

    it 'fails staging from staging' do
      content = create(:content, staging_state: 'staging')

      content.staging_errored!

      expect(content.reload.staging_state).to eq('staging_failed')
    end

    it 'clears a staging failure' do
      content = create(:content, staging_state: 'staging_failed')

      content.staging_failure_cleared!

      expect(content.reload.staging_state).to eq('staging_not_in_progress')
    end
  end

  describe '.latest_staging_activity' do
    before do
      create(:content, druid:, lock: 'lock-1', staging_state: 'staging_not_in_progress', updated_at: 1.minute.ago)
      create(:content, druid: 'druid:df123bc4589', lock: 'lock-1', staging_state: 'staging')
    end

    context 'when no content for the druid is staging or failed staging' do
      it 'returns nil' do
        expect(described_class.latest_staging_activity(druid:)).to be_nil
      end
    end

    context 'when content for the druid is staging, regardless of lock or immutability' do
      let!(:staging_content) do
        create(:content, druid:, lock: 'lock-2', immutable: true, staging_state: 'staging', updated_at: 2.minutes.ago)
      end

      it 'returns the staging content' do
        expect(described_class.latest_staging_activity(druid:)).to eq(staging_content)
      end
    end

    context 'when multiple contents for the druid are staging or failed staging' do
      let!(:latest_content) do
        create(:content, :mutable, druid:, lock: 'lock-3', staging_state: 'staging_failed',
                                   updated_at: 1.minute.ago)
      end

      before do
        create(:content, druid:, lock: 'lock-2', staging_state: 'staging', updated_at: 2.minutes.ago)
      end

      it 'returns the most recently updated' do
        expect(described_class.latest_staging_activity(druid:)).to eq(latest_content)
      end
    end
  end

  describe '.latest_staging_activities' do
    let(:other_druid) { 'druid:df123bc4589' }
    let(:no_activity_druid) { 'druid:gh123jk4567' }
    let!(:latest_content) do
      create(:content, druid:, lock: 'lock-2', staging_state: 'staging_failed', updated_at: 1.minute.ago)
    end
    let!(:other_content) { create(:content, druid: other_druid, lock: 'lock-1', staging_state: 'staging') }

    before do
      create(:content, druid:, lock: 'lock-1', staging_state: 'staging', updated_at: 2.minutes.ago)
      create(:content, druid: no_activity_druid, lock: 'lock-1', staging_state: 'staging_not_in_progress')
    end

    it 'returns the most recently updated staging activity of each druid that has one' do
      expect(described_class.latest_staging_activities(druids: [druid, other_druid, no_activity_druid]))
        .to eq(druid => latest_content, other_druid => other_content)
    end
  end

  describe '.delete_mutable_and_staged_files' do
    let(:staged_filepath) do
      StagingSupport.staging_filepath(druid:, filepath: 'folder1/image1.tif',
                                      staging_location: StagingSupport.locations.first)
    end
    let!(:mutable_content) { create(:content, :mutable, druid:) }
    let!(:immutable_content) { create(:content, druid:) }
    let!(:other_object_mutable_content) { create(:content, :mutable, druid: 'druid:df123bc4589') }
    let!(:multi_item_deposit_content) { create(:content, :multi_item_deposit, druid:) }

    before do
      FileUtils.mkdir_p(File.dirname(staged_filepath))
      FileUtils.touch(staged_filepath)
    end

    after do
      StagingSupport.delete_staged_files(druid:)
    end

    it "deletes manage files' mutable contents and staged files for the druid only" do
      described_class.delete_mutable_and_staged_files(druid:)

      expect(described_class.exists?(mutable_content.id)).to be false
      expect(described_class.exists?(immutable_content.id)).to be true
      expect(described_class.exists?(other_object_mutable_content.id)).to be true
      expect(described_class.exists?(multi_item_deposit_content.id)).to be true
      expect(StagingSupport.staged_files?(druid:)).to be false
    end

    context 'when deleting fails' do
      before do
        allow(described_class).to receive(:where).and_raise(ActiveRecord::ActiveRecordError)
        allow(Honeybadger).to receive(:notify)
      end

      it 'notifies without raising' do
        expect { described_class.delete_mutable_and_staged_files(druid:) }.not_to raise_error

        expect(Honeybadger).to have_received(:notify).with(ActiveRecord::ActiveRecordError, context: { druid: })
      end
    end
  end

  describe '#workflow_context' do
    context 'when performing OCR' do
      subject(:content) { build(:content, perform_ocr: true, ocr_languages: %w[English Spanish]) }

      it 'requests OCR in the languages' do
        expect(content.workflow_context(content_type: Cocina::Models::ObjectType.book))
          .to eq({ runOCR: true, ocrLanguages: %w[English Spanish] })
      end

      it 'is empty for a content type that cannot be OCRed' do
        expect(content.workflow_context(content_type: Cocina::Models::ObjectType.media)).to eq({})
      end
    end

    context 'when performing speech to text' do
      subject(:content) { build(:content, perform_speech_to_text: true) }

      it 'requests speech to text' do
        expect(content.workflow_context(content_type: Cocina::Models::ObjectType.media))
          .to eq({ runSpeechToText: true })
      end

      it 'is empty for a content type that speech to text cannot run on' do
        expect(content.workflow_context(content_type: Cocina::Models::ObjectType.book)).to eq({})
      end
    end

    context 'when not performing text extraction' do
      subject(:content) { build(:content, perform_ocr: false) }

      it 'is empty' do
        expect(content.workflow_context(content_type: Cocina::Models::ObjectType.book)).to eq({})
      end
    end
  end

  describe '#hierarchical_filepaths?' do
    let(:content) { create(:content, druid: 'druid:bc123df4567') }

    before do
      create(:content_file_binary, content:, filepath: 'file1.pdf')
    end

    context 'when a binary has a hierarchical filepath' do
      before do
        create(:content_file_binary, content:, filepath: 'folder1/file2.pdf')
      end

      it 'is true' do
        expect(content.hierarchical_filepaths?).to be true
      end
    end

    context 'when no binary has a hierarchical filepath' do
      it 'is false' do
        expect(content.hierarchical_filepaths?).to be false
      end
    end

    it 'memoizes the result' do
      content.hierarchical_filepaths?
      create(:content_file_binary, content:, filepath: 'folder1/file2.pdf')

      expect(content.hierarchical_filepaths?).to be false
    end
  end

  describe '#busy?' do
    it 'is true only while staging, discovering, or structuring' do
      expect(build(:content, staging_state: 'staging')).to be_busy
      expect(build(:content, mount_state: 'discovering')).to be_busy
      expect(build(:content, structuring_state: 'structuring')).to be_busy
      expect(build(:content, staging_state: 'staging_failed')).not_to be_busy
      expect(build(:content, structuring_state: 'structuring_failed')).not_to be_busy
    end
  end

  describe '.not_busy' do
    it 'excludes the contents that are staging, discovering, or structuring' do
      not_busy_contents = [create(:content, druid: 'druid:bc123df4567', staging_state: 'staging_failed'),
                           create(:content, druid: 'druid:cd234fg5678', structuring_state: 'structured')]
      create(:content, druid: 'druid:df345gh6789', staging_state: 'staging')
      create(:content, druid: 'druid:fg456hj7891', mount_state: 'discovering')
      create(:content, druid: 'druid:gh567jk8912', structuring_state: 'structuring')

      expect(described_class.not_busy).to match_array(not_busy_contents)
    end
  end

  describe '#start_structuring!' do
    subject(:content) { create(:content, druid:, structuring_state: 'structured') }

    before do
      allow(StructureFilesJob).to receive(:perform_later)
    end

    it 'starts structuring the content' do
      content.start_structuring!(append: true)

      expect(content.reload.structuring_state).to eq('structuring')
      expect(StructureFilesJob).to have_received(:perform_later).with(content:, append: true)
    end
  end

  describe 'structuring state' do
    subject(:content) { create(:content, druid:) }

    it 'keeps the result until it has been shown' do
      content.structuring_started!
      content.structuring_completed!
      expect(content).to be_structured

      content.structuring_result_shown!
      expect(content).to be_structuring_not_in_progress
    end

    it 'records a failure' do
      content.structuring_started!
      content.structuring_errored!

      expect(content).to be_structuring_failed
    end
  end

  describe '#start_staging!' do
    subject(:content) { create(:content, druid:, lock: 'lock-2', staging_state: 'staging_failed') }

    let(:user) { create(:user) }
    let!(:other_failed_content) { create(:content, druid:, lock: 'lock-1', staging_state: 'staging_failed') }
    let!(:other_object_failed_content) do
      create(:content, druid: 'druid:df123bc4589', lock: 'lock-1', staging_state: 'staging_failed')
    end

    before do
      allow(StageFilesJob).to receive(:perform_later)
    end

    it 'starts staging the content with the options' do
      content.start_staging!(user:, accession: true)

      expect(content.reload.staging_state).to eq('staging')
      expect(StageFilesJob).to have_received(:perform_later).with(content:, user:, accession: true)
    end

    it 'clears staging failures for other contents for the druid only' do
      content.start_staging!(user:)

      expect(other_failed_content.reload.staging_state).to eq('staging_not_in_progress')
      expect(other_object_failed_content.reload.staging_state).to eq('staging_failed')
    end

    it 'retries the staging of a Deposit of the druid whose staging failed' do
      tracked_deposit = create(:tracked_deposit, druid:, staging_failed_at: 1.hour.ago)

      content.start_staging!(user:)

      expect(tracked_deposit.reload.staging_failed_at).to be_nil
    end
  end
end
