# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DepositReportCsv::Export do
  subject(:csv) { described_class.as_csv(multi_item_deposit_action:, object_status_presenters:) }

  let(:multi_item_deposit_action) { create(:multi_item_deposit_action, step: 'submitted') }
  let(:object_status_presenters) do
    { 'druid:bc123df4567' => version_service_double(closed?: true),
      'druid:cd234fg5678' => version_service_double(accessioning?: true),
      'druid:fg456hj7890' => version_service_double }
      .map do |druid, version_service|
        ObjectStatusPresenter.new(druid:, process_errors: [], version_service:, content: nil,
                                  deposit_errors: druid == 'druid:fg456hj7890' ? ['Deposit failed'] : [])
      end
  end

  before do
    content = create(:content, druid: 'druid:bc123df4567')
    create(:content_file_binary, content:, filepath: 'image1.tif')
    create(:content_file_binary, content:, filepath: 'image2.tif')
    # Created out of manifest order, so that the rows must be ordered by manifest line.
    create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:cd234fg5678', path: 'folder2',
                                 manifest_line_number: 3, content_type: 'book', initial_version: false,
                                 discovery_warnings: ['Empty files: a.txt', 'Empty folders: b'],
                                 content_type_structure_warnings: ['No displayable image'])
    create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:bc123df4567', path: 'folder1',
                                 manifest_line_number: 2, content:, content_type: 'object', initial_version: true)
    create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:fg456hj7890', path: 'folder3',
                                 manifest_line_number: 4, content_type: 'image', initial_version: true)
  end

  it 'returns the headers and a row per MID Item Deposit in manifest order' do
    expect(csv).to eq(<<~CSV)
      Druid,Folder,Content type,Number of files,Deposit type,Status,Discovery warnings,File Check warnings
      bc123df4567,folder1,file,2,new item,Deposited,,
      cd234fg5678,folder2,book,,redeposit,Depositing...,Empty files: a.txt; Empty folders: b,No displayable image
      fg456hj7890,folder3,image,,new item,Deposit stopped,,
    CSV
  end
end
