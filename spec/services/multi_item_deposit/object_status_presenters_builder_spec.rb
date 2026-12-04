# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::ObjectStatusPresentersBuilder do
  subject(:object_status_presenters) { described_class.call(item_deposit_actions:, initiating:) }

  let(:initiating) { false }

  let(:item_deposit_actions) { [second_item_deposit_action, first_item_deposit_action, third_item_deposit_action] }
  let(:first_item_deposit_action) { build(:item_deposit_action, druid: 'druid:bc123df4567', content:) }
  let(:second_item_deposit_action) { build(:item_deposit_action, druid: 'druid:cd234fg5678') }
  let(:third_item_deposit_action) { build(:item_deposit_action, druid: 'druid:df345gh6789') }
  let(:druids) { ['druid:cd234fg5678', 'druid:bc123df4567', 'druid:df345gh6789'] }
  let(:content) { build(:content, staging_state: 'staging') }

  let(:objects_client) { instance_double(Dor::Services::Client::Objects) }
  let(:closed_status) do
    Dor::Services::Client::ObjectVersion::VersionStatus.new(open: false, openable: true, assembling: false,
                                                            accessioning: false, closeable: false)
  end
  let(:open_status) do
    Dor::Services::Client::ObjectVersion::VersionStatus.new(open: true, openable: false, assembling: false,
                                                            accessioning: false, closeable: true)
  end

  before do
    allow(Dor::Services::Client).to receive(:objects).and_return(objects_client)
    allow(objects_client).to receive_messages(
      statuses: { 'druid:bc123df4567' => open_status, 'druid:cd234fg5678' => closed_status,
                  'druid:df345gh6789' => closed_status },
      workflow_errors: { 'druid:bc123df4567' => [], 'druid:cd234fg5678' => [build(:workflow_error)],
                         'druid:df345gh6789' => [] }
    )
  end

  it 'returns presenters in the order of the Item Deposits, with their Processes in error from DSA' do
    expect(object_status_presenters.map(&:druid)).to eq(druids)

    expect(object_status_presenters.map(&:status)).to eq(%i[error staging deposited])
    expect(object_status_presenters[0].version_editable?).to be true
    expect(object_status_presenters[1].version_editable?).to be true

    expect(objects_client).to have_received(:workflow_errors).with(object_ids: druids).once
    expect(objects_client).to have_received(:statuses).with(object_ids: druids).once
  end

  context 'when the Content is not staging' do
    let(:content) { nil }

    it 'uses the bulk retrieved version status' do
      expect(object_status_presenters[1].status).to eq(:draft)
    end
  end

  context 'when initiating' do
    let(:initiating) { true }
    let(:second_item_deposit_action) do
      build(:item_deposit_action, druid: 'druid:cd234fg5678', deposit_errors: ['Deposit failed'])
    end

    it 'returns initiating for Item Deposits that have not started staging and have no deposit errors' do
      expect(object_status_presenters.map(&:status)).to eq(%i[deposit_stopped staging initiating])
      expect(object_status_presenters[0].deposit_errors).to eq(['Deposit failed'])
    end
  end

  context 'when there are no Item Deposits' do
    let(:item_deposit_actions) { [] }

    it 'returns no presenters without retrieving' do
      expect(object_status_presenters).to eq([])

      expect(objects_client).not_to have_received(:workflow_errors)
      expect(objects_client).not_to have_received(:statuses)
    end
  end
end
