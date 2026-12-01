# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::DepositStatusCountsComponent, type: :component do
  let(:component) { described_class.new(item_statuses:) }
  let(:item_statuses) do
    [presenter('druid:bc123df4567', version_service_double(closed?: true)),
     presenter('druid:cd234fg5678', version_service_double),
     presenter('druid:df345gh6789', version_service_double(closed?: true)),
     presenter('druid:fg456hj7890', version_service_double(accessioning?: true)),
     presenter('druid:gh567jk8901', version_service_double(closed?: true),
               content: build(:content, staging_state: 'staging_failed')),
     # Not yet in Solr
     nil].map do |object_status_presenter|
      MultiItemDeposit::ObjectStatusPresentersBuilder::ItemStatus.new(item_deposit_action: build(:item_deposit_action),
                                                                      object_status_presenter:)
    end
  end

  def presenter(druid, version_service, content: nil)
    ObjectStatusPresenter.new(solr_doc: SolrDocPresenter.new(solr_doc: build(:solr_item, druid:)),
                              version_service:, content:)
  end

  it 'renders a box for the items and for each status group, each in its own status region' do
    render_inline(component)

    boxes = page.all('#deposit-status-counts [role="status"][aria-atomic="true"]')
    expect(boxes.map { |box| [box.find('h3').text.strip, box.find('p').text.strip] })
      .to eq([['Number of items', '6'], ['Number in progress', '2'], ['Number with errors', '1'],
              ['Number not deposited', '1'], ['Number complete', '2']])
    expect(boxes[2]).to have_css('.text-danger')
  end

  context 'when there are no errors' do
    let(:item_statuses) { [] }

    it 'renders zero counts, with the error count marked as a success' do
      render_inline(component)

      boxes = page.all('#deposit-status-counts [role="status"]')
      expect(boxes.map { |box| box.find('p').text.strip }).to eq(%w[0 0 0 0 0])
      expect(boxes[2]).to have_css('.text-success')
    end
  end
end
