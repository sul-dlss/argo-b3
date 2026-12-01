# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::DiscoverySummaryTableComponent, type: :component do
  let(:component) { described_class.new(multi_item_deposit_action:) }
  let(:multi_item_deposit_action) { create(:multi_item_deposit_action) }

  context 'when Item Deposits have discovery errors, warnings, or neither' do
    before do
      create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:fg456hj7890', path: 'folder4',
                                   manifest_line_number: 2)
      create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:df345gh6789', path: 'folder3',
                                   manifest_line_number: 3, discovery_warnings: ['Version cannot be opened'])
      create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:cd234fg5678', path: 'folder2',
                                   manifest_line_number: 5,
                                   discovery_errors: ['Object not found'], discovery_warnings: ['Empty files: a.txt'])
      create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:bc123df4567', path: 'folder1',
                                   manifest_line_number: 4, discovery_errors: ['Not an Item'])
      # Another Multi-Item Deposit's Item Deposit.
      create(:item_deposit_action, druid: 'druid:gh567jk8901', discovery_warnings: ['Version cannot be opened'])
    end

    it 'renders a row for every Item Deposit, errors first, then warnings, then OK' do
      render_inline(component)

      table = page.find('table[aria-label="Summary"]')
      expect(table).to have_css('caption', text: 'Summary')
      expect(table.all('th').map { |header| header.text.strip })
        .to eq(['Manifest line number', 'Druid', 'Folder', 'Status'])

      rows = table.all('tbody tr')
      expect(rows.map { |row| row.all('td').map { |cell| cell.text.squish } })
        .to eq([['4', 'bc123df4567 (opens in new tab)', 'folder1', 'Error: Not an Item'],
                ['5', 'cd234fg5678 (opens in new tab)', 'folder2', 'Error: Object not found Empty files: a.txt'],
                ['3', 'df345gh6789 (opens in new tab)', 'folder3', 'Version cannot be opened'],
                ['2', 'fg456hj7890 (opens in new tab)', 'folder4', 'OK']])
      expect(rows[0]).to have_link('bc123df4567 (opens in new tab)', href: '/objects/druid:bc123df4567')
      expect(rows[0]).to have_css('a[target="_blank"][rel="noopener"]')

      # Only errors are styled as errors, with an icon and a prefix for screen readers.
      expect(rows[0]).to have_css('td > span.text-danger i.bi-exclamation-triangle-fill[aria-hidden="true"]')
      expect(rows[0]).to have_css('td > span.text-danger span.visually-hidden', text: 'Error:')
      expect(rows[1]).to have_css('ul li > span.text-danger', text: 'Object not found')
      expect(rows[1]).to have_css('ul li > span:not(.text-danger)', text: 'Empty files: a.txt')
      expect(rows[2]).to have_css('td > span:not(.text-danger)', text: 'Version cannot be opened')
      expect(rows[2]).to have_no_css('.text-danger')
    end
  end

  context 'when no Item Deposits have discovery errors or warnings' do
    before do
      create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:bc123df4567', path: 'folder1')
    end

    it 'renders the Item Deposits as OK' do
      render_inline(component)

      rows = page.find('table[aria-label="Summary"]').all('tbody tr')
      expect(rows.map { |row| row.all('td').drop(1).map { |cell| cell.text.squish } })
        .to eq([['bc123df4567 (opens in new tab)', 'folder1', 'OK']])
    end
  end
end
