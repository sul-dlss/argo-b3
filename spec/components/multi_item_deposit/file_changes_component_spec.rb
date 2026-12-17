# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::FileChangesComponent, type: :component do
  let(:component) { described_class.new(multi_item_deposit_action:, first_file_changes:) }
  let(:first_file_changes) do
    MultiItemDeposit::StructureResults::FirstFileChanges.new(file_changes:, truncated:)
  end
  let(:truncated) { false }
  let(:multi_item_deposit_action) { build_stubbed(:multi_item_deposit_action) }

  def file_change(druid, filepath, change_type)
    MultiItemDeposit::StructureResults::FileChange.new(druid:, filepath:, change_type:)
  end

  context 'when there are no more file changes than are displayed' do
    let(:file_changes) do
      [file_change('druid:bc123df4567', 'a.tif', 'deleted'),
       file_change('druid:bc123df4567', 'folder1/b.tif', 'added'),
       file_change('druid:cd234fg5678', 'page1.tif', 'updated')]
    end

    it 'renders a row for every file change, linking each druid to its object in a new tab' do
      render_inline(component)

      table = page.find('table[aria-label="File changes"]')
      expect(table.all('th').map { |header| header.text.strip }).to eq(['Druid', 'File', "What's changing"])
      rows = table.all('tbody tr')
      expect(rows.map { |row| row.all('td').map { |cell| cell.text.squish } })
        .to eq([['bc123df4567 (opens in new tab)', 'a.tif', 'deleted'],
                ['bc123df4567 (opens in new tab)', 'folder1/b.tif', 'added'],
                ['cd234fg5678 (opens in new tab)', 'page1.tif', 'updated']])
      expect(rows[0]).to have_link('bc123df4567 (opens in new tab)', href: '/objects/druid:bc123df4567')
      expect(rows[0]).to have_css('a[target="_blank"][rel="noopener"]')
    end

    it 'renders a link to download the report before the table' do
      render_inline(component)

      expect(page).to have_link(
        'Download report', href: "/multi_item_deposit_actions/#{multi_item_deposit_action.id}/file_changes_report"
      )
      expect(page).to have_xpath('//a[normalize-space()="Download report"]/following::table')
    end

    it 'does not say that only some file changes are displayed' do
      render_inline(component)

      expect(page).to have_no_text('Only 100 files are displayed.')
    end
  end

  context 'when there are more file changes than are displayed' do
    let(:file_changes) do
      Array.new(100) { |index| file_change('druid:bc123df4567', format('file%03d.txt', index), 'added') }
    end
    let(:truncated) { true }

    it 'renders them and says that the report has them all' do
      render_inline(component)

      rows = page.all('table[aria-label="File changes"] tbody tr')
      expect(rows.size).to eq(100)
      expect(page).to have_css('p', exact_text: 'Only 100 files are displayed. ' \
                                                'Download the report to see all file changes.')
      expect(page).to have_xpath('//p[starts-with(normalize-space(), "Only 100 files")]/following::table')
    end
  end
end
