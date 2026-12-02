# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::DepositStatus do
  subject(:deposit_status) { described_class.new(item_deposit_actions:, object_status_presenters:) }

  let(:version_services) do
    { 'druid:bc123df4567' => version_service_double(closed?: true),
      'druid:cd234fg5678' => version_service_double(assembling?: true),
      'druid:df345gh6789' => version_service_double(version: 2),
      'druid:fg456hj7890' => version_service_double(closed?: true),
      'druid:gh567jk8901' => version_service_double }
  end
  # The last MID Item Deposit's object is not yet in Solr.
  let(:item_deposit_actions) do
    [*version_services.keys, 'druid:hj678km9012'].map { |druid| build(:item_deposit_action, druid:) }
  end
  let(:object_status_presenters) do
    version_services.map do |druid, version_service|
      ObjectStatusPresenter.new(solr_doc: SolrDocPresenter.new(solr_doc: build(:solr_item, druid:)),
                                version_service:, content: nil)
    end
  end

  it 'counts every MID Item Deposit, those without objects in Solr as in progress' do
    expect(deposit_status.item_count).to eq(6)
    expect(deposit_status.counts).to eq(errors: 0, not_deposited: 2, in_progress: 2, complete: 2)
  end

  it 'sorts the objects by status group, keeping their order within each group' do
    expect(deposit_status.sorted_object_status_presenters.map(&:druid))
      .to eq(%w[druid:df345gh6789 druid:gh567jk8901 druid:cd234fg5678 druid:bc123df4567 druid:fg456hj7890])
  end

  context 'when an object has workflow errors' do
    let(:item_deposit_actions) do
      %w[druid:bc123df4567 druid:cd234fg5678].map do |druid|
        build(:item_deposit_action, druid:)
      end
    end
    let(:object_status_presenters) do
      deposited_doc = build(:solr_item, druid: 'druid:bc123df4567')
      error_doc = build(:solr_item, druid: 'druid:cd234fg5678', workflow_errors: ['accessionWF:shelve:Failed'])
      [ObjectStatusPresenter.new(solr_doc: SolrDocPresenter.new(solr_doc: deposited_doc),
                                 version_service: version_service_double(closed?: true), content: nil),
       ObjectStatusPresenter.new(solr_doc: SolrDocPresenter.new(solr_doc: error_doc),
                                 version_service: version_service_double, content: nil)]
    end

    it 'counts it with errors and sorts it first' do
      expect(deposit_status.counts).to eq(errors: 1, not_deposited: 0, in_progress: 0, complete: 1)
      expect(deposit_status.sorted_object_status_presenters.map(&:druid))
        .to eq(%w[druid:cd234fg5678 druid:bc123df4567])
    end
  end

  context 'when a MID Item Deposit could not be started' do
    let(:item_deposit_actions) do
      [build(:item_deposit_action, druid: 'druid:bc123df4567'),
       build(:item_deposit_action, druid: 'druid:gh567jk8901', deposit_errors: ['Deposit failed'])]
    end

    it 'counts it with errors and sorts it first, though its object is registered' do
      expect(deposit_status.counts).to eq(errors: 1, not_deposited: 0, in_progress: 0, complete: 1)
      expect(deposit_status.sorted_object_status_presenters.map(&:druid))
        .to eq(%w[druid:gh567jk8901 druid:bc123df4567])
    end
  end
end
