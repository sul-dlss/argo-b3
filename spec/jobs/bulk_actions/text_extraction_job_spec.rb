# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BulkActions::TextExtractionJob do
  subject(:job) { described_class.new(bulk_action:, druids: [druid], ocr_languages: languages) }

  let(:druid) { 'druid:bb111cc2222' }
  let(:languages) { ['English'] }

  let(:bulk_action) { create(:bulk_action) }

  let(:job_item) do
    described_class::JobItem.new(druid:, index: 0, job:).tap do |job_item|
      allow(job_item).to receive_messages(check_update_ability?: true, cocina_object:)
    end
  end

  let(:cocina_object) { instance_double(Cocina::Models::DRO) }
  let(:text_extraction) do
    instance_double(Sdr::TextExtraction, call: true, possible?: true, workflow_name: 'ocrWF', version: 3)
  end
  let(:version_service) { version_service_double(open?: false, assembling?: false) }

  before do
    allow(described_class::JobItem).to receive(:new).and_return(job_item)
    allow(Sdr::VersionService).to receive(:new).and_return(version_service)
    allow(Sdr::TextExtraction).to receive(:new).and_return(text_extraction)
  end

  it 'performs the job' do
    job.perform_now

    expect(job_item).to have_received(:check_update_ability?)
    expect(Sdr::VersionService).to have_received(:new).with(druid:)
    expect(Sdr::TextExtraction).to have_received(:new).with(cocina_object, languages:, already_opened: false)
    expect(text_extraction).to have_received(:call)
    expect(TrackedDeposit.sole).to have_attributes(druid:, version: 3, user_id: bulk_action.user_id,
                                                   bulk_action_id: bulk_action.id)

    expect(bulk_action.reload.druid_count_total).to eq(1)
    expect(bulk_action.druid_count_success).to eq(1)
    expect(bulk_action.druid_count_fail).to eq(0)
  end

  context 'when text extraction is not possible for the object' do
    before do
      allow(text_extraction).to receive(:possible?).and_return(false)
    end

    it 'records a failure, without tracking a Deposit' do
      job.perform_now

      expect(text_extraction).not_to have_received(:call)
      expect(TrackedDeposit.count).to eq(0)

      expect(bulk_action.reload.druid_count_success).to eq(0)
      expect(bulk_action.druid_count_fail).to eq(1)
    end
  end

  context 'when the object is currently assembling' do
    before do
      allow(version_service).to receive(:assembling?).and_return(true)
    end

    it 'records a failure' do
      job.perform_now

      expect(text_extraction).not_to have_received(:call)

      expect(bulk_action.reload.druid_count_success).to eq(0)
      expect(bulk_action.druid_count_fail).to eq(1)
    end
  end

  context 'when tracking the Deposit fails' do
    before do
      allow(TrackedDeposit).to receive(:track!).and_raise(ActiveRecord::ConnectionNotEstablished)
      allow(Honeybadger).to receive(:notify)
    end

    it 'reports the failure, still recording a success' do
      job.perform_now

      expect(Honeybadger).to have_received(:notify).with(an_instance_of(ActiveRecord::ConnectionNotEstablished))
      expect(bulk_action.reload.druid_count_success).to eq(1)
    end
  end

  context 'when the user is not authorized to update the object' do
    before do
      allow(job_item).to receive(:check_update_ability?).and_return(false)
    end

    it 'does not start text extraction' do
      job.perform_now

      expect(text_extraction).not_to have_received(:call)
    end
  end
end
