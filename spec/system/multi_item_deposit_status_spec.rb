# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Multi-item deposit status' do
  let(:user) { create(:user) }
  let(:multi_item_deposit_action) { create(:multi_item_deposit_action, user:, step: 'submitted') }
  let(:open_status) do
    Dor::Services::Client::ObjectVersion::VersionStatus.new(versionId: 1, open: true, openable: false,
                                                            assembling: false, accessioning: false, closeable: true)
  end
  let(:closed_status) do
    Dor::Services::Client::ObjectVersion::VersionStatus.new(open: false, openable: true, assembling: false,
                                                            accessioning: false, closeable: false)
  end
  let(:statuses) { { 'druid:bc123df4567' => open_status, 'druid:cd234fg5678' => open_status } }

  before do
    create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:bc123df4567')
    create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:cd234fg5678')
    allow(Settings.reload_intervals).to receive(:multi_item_deposit_show).and_return(500)
    allow(Searchers::ItemByDruid).to receive(:call) do |druids:, **|
      druids.map { |druid| SearchResults::Item.new(solr_doc: build(:solr_item, druid:)) }
    end
    allow(Sdr::VersionService).to receive(:statuses) { statuses }

    sign_in user
  end

  def count_values
    page.all('#deposit-status-counts [role="status"] p').map(&:text)
  end

  it 'changes only the live regions of the counts that change on refresh' do
    visit multi_item_deposit_action_path(multi_item_deposit_action)

    expect(count_values).to eq(%w[2 0 0 2 0])
    expect(accessibility_node('#deposit-status-counts [role="status"]:last-child'))
      .to include(role: 'status', properties: include(atomic: true, live: 'polite'))

    # Marks each count's element, so it can be seen whether a refresh replaced it.
    page.execute_script(<<~JS)
      document.querySelectorAll('#deposit-status-counts [role="status"] p').forEach((element) => {
        element.originalText = element.textContent
        element.unchangedSinceVisit = true
      })
    JS

    statuses['druid:bc123df4567'] = closed_status

    expect(page).to have_css('#deposit-status-counts [role="status"]', text: 'Number complete 1', normalize_ws: true)
    expect(count_values).to eq(%w[2 0 0 1 1])
    # The unchanged counts' elements and text are kept; only the changed counts' text changes.
    unchanged = page.evaluate_script(<<~JS)
      [...document.querySelectorAll('#deposit-status-counts [role="status"] p')]
        .map((element) => element.unchangedSinceVisit === true && element.textContent === element.originalText)
    JS
    expect(unchanged).to eq([true, true, true, false, false])
  end
end
