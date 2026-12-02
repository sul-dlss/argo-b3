# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FileChangesReportCsv::Export do
  subject(:csv) { described_class.as_csv(multi_item_deposit_action:) }

  let(:multi_item_deposit_action) { create(:multi_item_deposit_action) }

  before do
    second = create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:cd234fg5678',
                                          manifest_line_number: 3)
    first = create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:bc123df4567',
                                         manifest_line_number: 2)
    create(:item_deposit_file_change, item_deposit_action: second, filepath: 'page1.tif', change_type: 'updated')
    create(:item_deposit_file_change, item_deposit_action: first, filepath: 'folder1/b.tif', change_type: 'added')
    create(:item_deposit_file_change, item_deposit_action: first, filepath: 'a.tif', change_type: 'deleted')
  end

  it 'lists each file change with bare druids, in manifest order and then filepath order' do
    expect(csv).to eq(<<~CSV)
      Druid,File,What's changing
      bc123df4567,a.tif,deleted
      bc123df4567,folder1/b.tif,added
      cd234fg5678,page1.tif,updated
    CSV
  end
end
