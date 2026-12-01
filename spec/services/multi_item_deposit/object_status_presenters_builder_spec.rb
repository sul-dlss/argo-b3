# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::ObjectStatusPresentersBuilder do
  subject(:item_statuses) { described_class.call(item_deposit_actions:, initiating:) }

  let(:object_status_presenters) { item_statuses.filter_map(&:object_status_presenter) }

  let(:initiating) { false }

  let(:item_deposit_actions) { [second_item_deposit_action, first_item_deposit_action, missing_item_deposit_action] }
  let(:first_item_deposit_action) { build(:item_deposit_action, druid: 'druid:bc123df4567', content:) }
  let(:second_item_deposit_action) { build(:item_deposit_action, druid: 'druid:cd234fg5678') }
  let(:missing_item_deposit_action) { build(:item_deposit_action, druid: 'druid:df345gh6789') }
  let(:druids) { ['druid:cd234fg5678', 'druid:bc123df4567', 'druid:df345gh6789'] }
  let(:content) { build(:content, staging_state: 'staging') }

  let(:first_document) { SearchResults::Item.new(solr_doc: build(:solr_item, druid: 'druid:bc123df4567')) }
  let(:second_document) do
    SearchResults::Item.new(solr_doc: build(:solr_item, druid: 'druid:cd234fg5678',
                                                        workflow_errors: ['accessionWF:shelve:Oops']))
  end
  let(:closed_status) do
    Dor::Services::Client::ObjectVersion::VersionStatus.new(open: false, openable: true, assembling: false,
                                                            accessioning: false, closeable: false)
  end
  let(:open_status) do
    Dor::Services::Client::ObjectVersion::VersionStatus.new(open: true, openable: false, assembling: false,
                                                            accessioning: false, closeable: true)
  end

  before do
    allow(Searchers::ItemByDruid).to receive(:call).and_return([first_document, second_document])
    allow(Sdr::VersionService).to receive(:statuses)
      .and_return({ 'druid:bc123df4567' => open_status, 'druid:cd234fg5678' => closed_status,
                    'druid:df345gh6789' => closed_status })
  end

  it 'returns a status for every Item Deposit, with presenters for those with a Solr doc, sorted by status group' do
    # The error, then the staging one and the one not in Solr (both in progress), in the order given.
    expect(item_statuses.map { |item_status| item_status.item_deposit_action.druid })
      .to eq(['druid:cd234fg5678', 'druid:bc123df4567', 'druid:df345gh6789'])
    expect(item_statuses.map(&:status)).to eq(%i[error staging] + [nil])
    expect(item_statuses.map(&:status_group)).to eq(%i[errors in_progress in_progress])

    expect(object_status_presenters.map(&:druid)).to eq(['druid:cd234fg5678', 'druid:bc123df4567'])
    expect(object_status_presenters[0].version_editable?).to be true
    expect(object_status_presenters[1].version_editable?).to be true

    expect(Searchers::ItemByDruid).to have_received(:call)
      .with(druids:, user_scope: nil, fields: [Search::Fields::ID, Search::Fields::WORKFLOW_ERRORS]).once
    expect(Sdr::VersionService).to have_received(:statuses).with(druids:).once
  end

  context 'when the Item Deposits have statuses in every group' do
    let(:item_deposit_actions) do
      %w[druid:bc123df4567 druid:cd234fg5678 druid:df345gh6789 druid:fg456hj7890 druid:gh567jk8901]
        .map { |druid| build(:item_deposit_action, druid:) }
    end
    let(:druids) { item_deposit_actions.map(&:druid) }
    let(:accessioning_status) do
      Dor::Services::Client::ObjectVersion::VersionStatus.new(open: false, openable: false, assembling: false,
                                                              accessioning: true, closeable: false)
    end

    before do
      allow(Searchers::ItemByDruid).to receive(:call).and_return(
        [SearchResults::Item.new(solr_doc: build(:solr_item, druid: 'druid:bc123df4567')),
         SearchResults::Item.new(solr_doc: build(:solr_item, druid: 'druid:cd234fg5678')),
         SearchResults::Item.new(solr_doc: build(:solr_item, druid: 'druid:df345gh6789',
                                                             workflow_errors: ['accessionWF:shelve:Oops'])),
         SearchResults::Item.new(solr_doc: build(:solr_item, druid: 'druid:fg456hj7890')),
         SearchResults::Item.new(solr_doc: build(:solr_item, druid: 'druid:gh567jk8901'))]
      )
      allow(Sdr::VersionService).to receive(:statuses)
        .and_return({ 'druid:bc123df4567' => closed_status, 'druid:cd234fg5678' => accessioning_status,
                      'druid:df345gh6789' => closed_status, 'druid:fg456hj7890' => open_status,
                      'druid:gh567jk8901' => closed_status })
    end

    it 'sorts errors, then not deposited, then in progress, then complete, in the order given within each' do
      expect(item_statuses.map { |item_status| [item_status.item_deposit_action.druid, item_status.status] })
        .to eq([['druid:df345gh6789', :error], ['druid:fg456hj7890', :draft], ['druid:cd234fg5678', :depositing],
                ['druid:bc123df4567', :deposited], ['druid:gh567jk8901', :deposited]])
    end
  end

  context 'when a MID Item Deposit has a Deposit start failure' do
    let(:first_item_deposit_action) do
      build(:item_deposit_action, druid: 'druid:bc123df4567', deposit_errors: ['Deposit failed'])
    end
    let(:second_item_deposit_action) { build(:item_deposit_action, druid: 'druid:cd234fg5678') }

    before do
      allow(Searchers::ItemByDruid).to receive(:call).and_return(
        [first_document, SearchResults::Item.new(solr_doc: build(:solr_item, druid: 'druid:cd234fg5678'))]
      )
    end

    it 'groups it with the errors, whatever its object status' do
      expect(item_statuses.map { |item_status| [item_status.item_deposit_action.druid, item_status.status_group] })
        .to eq([['druid:bc123df4567', :errors], ['druid:df345gh6789', :in_progress],
                ['druid:cd234fg5678', :complete]])
    end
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
    let(:third_item_deposit_action) { build(:item_deposit_action, druid: 'druid:df345gh6789') }
    let(:item_deposit_actions) { [second_item_deposit_action, first_item_deposit_action, third_item_deposit_action] }
    let(:third_document) { SearchResults::Item.new(solr_doc: build(:solr_item, druid: 'druid:df345gh6789')) }

    before do
      allow(Searchers::ItemByDruid).to receive(:call).and_return([first_document, second_document, third_document])
    end

    it 'returns initiating for Item Deposits that have not started staging and have no deposit errors' do
      expect(item_statuses.map(&:status)).to eq(%i[error staging initiating])
    end
  end

  context 'when there are no Item Deposits' do
    let(:item_deposit_actions) { [] }

    it 'returns no statuses without retrieving' do
      expect(item_statuses).to eq([])

      expect(Searchers::ItemByDruid).not_to have_received(:call)
      expect(Sdr::VersionService).not_to have_received(:statuses)
    end
  end
end
