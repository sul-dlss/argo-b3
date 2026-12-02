# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Aggregate report', :solr do
  before do
    create(:solr_item, druid: 'druid:bc123df4567', content_type: 'map')
    create(:solr_item, druid: 'druid:cd234fg5678', content_type: 'book')
    create(:solr_item, druid: 'druid:df345gh6789', content_type: 'map')
    sign_in(create(:user, :reader))
  end

  it 'reports on a druid list, linking each value to a search for exactly those objects' do
    visit aggregate_report_path

    # Generating needs a druid list and a section.
    expect(page).to have_button('Generate report', disabled: true)
    fill_in 'Enter druid list', with: "bc123df4567\ndruid:cd234fg5678"
    expect(page).to have_button('Generate report', disabled: true)
    check 'Content type'
    expect(page).to have_button('Generate report', disabled: false)
    fill_in 'Enter druid list', with: ' '
    expect(page).to have_button('Generate report', disabled: true)
    fill_in 'Enter druid list', with: "bc123df4567\ndruid:cd234fg5678"

    click_button 'Generate report'

    expect(page).to have_css('h2', text: 'Report for 2 objects')
    # The form keeps its choices.
    expect(page).to have_field('Enter druid list', with: "bc123df4567\ncd234fg5678")
    expect(page).to have_field('Content type', checked: true)

    # The section loads in its own frame.
    within 'turbo-frame#aggregate-report-content_type' do
      expect(page.all('tbody tr').map { |row| row.all('td').map(&:text) }).to eq([%w[book 1], %w[map 1]])
      click_link 'map'
    end

    # Of the druid list's objects, only the map; not the map outside the list.
    expect(page).to have_css('li', text: 'Druid list of 2 druids')
    expect(page).to have_text('(1 found)')
    expect(page).to have_text('bc123df4567')
    expect(page).to have_no_text('df345gh6789')
  end

  it 'reports on all objects' do
    visit aggregate_report_path

    choose 'All objects'
    check 'Totals'
    click_button 'Generate report'

    expect(page).to have_css('h2', text: 'Report for 3 objects')
    expect(page).to have_css('p', text: 'All objects')
    within 'turbo-frame#aggregate-report-totals' do
      expect(page).to have_css('.show-box', text: 'Total files')
    end
  end
end
