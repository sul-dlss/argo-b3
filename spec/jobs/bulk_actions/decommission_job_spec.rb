# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BulkActions::DecommissionJob do
  subject(:job) { described_class.new(bulk_action:, druids: [druid], jira_ticket: 'SDRO-123') }

  let(:druid) { 'druid:bb111cc2222' }
  let(:bulk_action) { create(:bulk_action, user:) }
  let(:user) { create(:user, :admin) }
  let(:log) { File.read(bulk_action.log_filepath) }

  before do
    allow(Sdr::DecommissionService).to receive(:call).and_return(3)
  end

  after do
    bulk_action.remove_output_directory!
  end

  context 'when the item is decommissioned' do
    it 'decommissions the item with the ticket, tracking the Deposit of the new version' do
      job.perform_now

      expect(Sdr::DecommissionService).to have_received(:call)
        .with(druid:, jira_ticket: 'SDRO-123', user_name: user.sunetid, lane_id: 'low')
      expect(TrackedDeposit.sole).to have_attributes(druid:, version: 3, user_id: user.id,
                                                     bulk_action_id: bulk_action.id)
      expect(bulk_action.reload.druid_count_success).to eq(1)
      expect(bulk_action.druid_count_fail).to eq(0)
      expect(log).to include('Success: Decommissioned and started accessioning')
    end
  end

  context 'when the item was already decommissioned' do
    before do
      allow(Sdr::DecommissionService).to receive(:call).and_return(nil)
    end

    it 'succeeds, without tracking a Deposit' do
      job.perform_now

      expect(TrackedDeposit.count).to eq(0)
      expect(bulk_action.reload.druid_count_success).to eq(1)
      expect(log).to include('Success: Already decommissioned')
    end
  end

  context 'when the item cannot be decommissioned' do
    before do
      allow(Sdr::DecommissionService).to receive(:call)
        .and_raise(Sdr::DecommissionService::CannotDecommissionError, 'This item has a draft.')
      allow(Honeybadger).to receive(:notify)
    end

    it 'fails the item with the reason, without notifying or tracking a Deposit' do
      job.perform_now

      expect(TrackedDeposit.count).to eq(0)
      expect(bulk_action.reload.druid_count_fail).to eq(1)
      expect(log).to include('Error: This item has a draft.')
      expect(Honeybadger).not_to have_received(:notify)
    end
  end

  context 'when the user is not an admin' do
    let(:user) { create(:user) }

    it 'does not decommission the item' do
      job.perform_now

      expect(Sdr::DecommissionService).not_to have_received(:call)
      expect(bulk_action.reload.druid_count_fail).to eq(1)
      expect(log).to include('Error: Not authorized to decommission')
    end
  end
end
