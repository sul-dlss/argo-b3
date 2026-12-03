# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::DepositStatusComponent, type: :component do
  let(:component) { described_class.new(multi_item_deposit_action:, deposit_status:) }
  let(:multi_item_deposit_action) { create(:multi_item_deposit_action, step: 'submitted', description: 'My deposit') }
  let(:deposit_status) do
    item_deposit_actions = version_services.keys.map { |druid| build(:item_deposit_action, druid:) }
    MultiItemDeposit::DepositStatus.new(item_deposit_actions:, object_status_presenters:)
  end
  let(:version_services) do
    { 'druid:bc123df4567' => version_service_double(closed?: true),
      'druid:cd234fg5678' => version_service_double(closed?: true),
      'druid:df345gh6789' => version_service_double,
      'druid:fg456hj7890' => version_service_double(assembling?: true) }
  end
  let(:process_errors) { {} }
  let(:object_status_presenters) do
    version_services.map do |druid, version_service|
      ObjectStatusPresenter.new(druid:, process_errors: process_errors.fetch(druid, []), version_service:, content: nil)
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
      .to eq([['Total items', '4'], ['Items in progress', '1'], ['Items with errors', '0'],
              ['Items not deposited', '1'], ['Items complete', '2']])
  end

  it 'marks the errors box as successful when there are none' do
    render_inline(component)

    expect(page).to have_css('.card.text-success', text: 'Items with errors')
  end

  context 'when an object has errors' do
    let(:process_errors) { { 'druid:bc123df4567' => [build(:workflow_error)] } }

    it 'marks the errors box as an error' do
      render_inline(component)

      expect(page).to have_css('.card.text-danger', text: 'Items with errors 1', normalize_ws: true)
    end
  end
end
