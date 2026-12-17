# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::StructureResultsTabsComponent, type: :component do
  let(:component) { described_class.new(multi_item_deposit_action:, summary:, first_file_changes:) }
  let(:first_file_changes) do
    MultiItemDeposit::StructureResults::FirstFileChanges.new(file_changes:, truncated: false)
  end
  let(:multi_item_deposit_action) do
    create(:multi_item_deposit_action, structuring_started_at: 1.minute.ago, structuring_completed_at: Time.current)
  end
  let(:summary) do
    MultiItemDeposit::StructureResults::Summary.new(item_count: 1, items_with_errors_count: 0, file_count: 1,
                                                    file_size: 1000, mime_types: ['image/tiff'])
  end
  let(:file_changes) do
    [MultiItemDeposit::StructureResults::FileChange.new(druid: 'druid:bc123df4567', filepath: 'page1.tif',
                                                        change_type: 'updated')]
  end

  before do
    create(:item_deposit_action, multi_item_deposit_action:, druid: 'druid:bc123df4567')
  end

  it 'renders the Results tab first and selected, with the summary and the summary table' do
    render_inline(component)

    expect(page.all('[role="tab"]').map { |tab| tab.text.strip }).to eq(['Results', 'File changes'])
    expect(page).to have_css('[role="tab"][aria-selected="true"]', exact_text: 'Results')
    results_pane = page.find('[role="tabpanel"].active')
    expect(results_pane).to have_css('h3', text: 'Summary')
    expect(results_pane).to have_css('table[aria-label="Summary"]')
    expect(results_pane).to have_no_css('table[aria-label="File changes"]')
  end

  it 'renders the file changes in the File changes tab' do
    render_inline(component)

    tab = page.find('[role="tab"]', exact_text: 'File changes')
    expect(tab['aria-selected']).to eq('false')
    file_changes_pane = page.find(tab['data-bs-target'])
    expect(file_changes_pane).to have_css('table[aria-label="File changes"] td', text: 'page1.tif')
  end

  it 'renders a link to download the structural metadata on its own row, before the tabs' do
    render_inline(component)

    expect(page).to have_link(
      'Download structural metadata',
      href: "/multi_item_deposit_actions/#{multi_item_deposit_action.id}/structural_csv"
    )
    expect(page).to have_xpath('//a[normalize-space()="Download structural metadata"]/following::*[@role="tablist"]')
  end

  context 'when there are no file changes' do
    let(:file_changes) { [] }

    it 'renders only the Results tab' do
      render_inline(component)

      expect(page.all('[role="tab"]').map { |tab| tab.text.strip }).to eq(['Results'])
      expect(page).to have_no_css('table[aria-label="File changes"]')
    end
  end
end
