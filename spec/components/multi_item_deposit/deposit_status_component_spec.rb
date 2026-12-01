# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::DepositStatusComponent, type: :component do
  let(:component) { described_class.new(multi_item_deposit_action:, deposit_status:) }
  let(:multi_item_deposit_action) { create(:multi_item_deposit_action, step: 'submitted', description: 'My deposit') }
  let(:deposit_status) do
    # The last MID Item Deposit's object is not yet in Solr.
    item_deposit_actions = %w[druid:bc123df4567 druid:cd234fg5678 druid:df345gh6789 druid:fg456hj7890]
                           .map { |druid| build(:item_deposit_action, druid:) }
    MultiItemDeposit::DepositStatus.new(item_deposit_actions:, object_status_presenters:)
  end
  let(:object_status_presenters) do
    { 'druid:bc123df4567' => version_service_double(closed?: true),
      'druid:cd234fg5678' => version_service_double(closed?: true),
      'druid:df345gh6789' => version_service_double }
      .map do |druid, version_service|
        ObjectStatusPresenter.new(solr_doc: SolrDocPresenter.new(solr_doc: build(:solr_item, druid:)),
                                  version_service:, content: nil)
      end
  end

  it 'renders the heading, the description, and a link to download the report' do
    render_inline(component) { |status_component| status_component.with_description { 'The description' } }

    expect(page).to have_css('h2', text: 'Deposit status')
    expect(page).to have_text('The description')
    expect(page).to have_link("Download report for Multi-item deposit #{multi_item_deposit_action.id}",
                              href: "/multi_item_deposit_actions/#{multi_item_deposit_action.id}/deposit_report")
  end

  it 'renders each count in its own live region, read with its heading' do
    render_inline(component)

    boxes = page.all('#deposit-status-counts [role="status"][aria-atomic="true"]')
    expect(boxes.map { |box| [box.find('h3').text.strip, box.find('p').text.strip] })
      .to eq([['Number of items', '4'], ['Number in progress', '1'], ['Number with errors', '0'],
              ['Number not deposited', '1'], ['Number complete', '2']])
  end

  it 'marks the errors box as successful when there are none' do
    render_inline(component)

    expect(page).to have_css('.card.text-success', text: 'Number with errors')
  end

  context 'when an object has errors' do
    let(:object_status_presenters) do
      [ObjectStatusPresenter.new(solr_doc: SolrDocPresenter.new(
        solr_doc: build(:solr_item, druid: 'druid:bc123df4567', workflow_errors: ['accessionWF:shelve:Failed'])
      ), version_service: version_service_double, content: nil)]
    end

    it 'marks the errors box as an error' do
      render_inline(component)

      expect(page).to have_css('.card.text-danger', text: 'Number with errors 1', normalize_ws: true)
    end
  end
end
