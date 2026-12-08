# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Notification toasts', :solr do
  let(:user) { create(:user, :reader) }

  before do
    create(:solr_item, title: 'Map of California')
    create(:solr_item, title: 'Map of Oregon')
    sign_in(user)
  end

  # The number of this tab's Action Cable subscriptions to the user's notifications stream.
  def notifications_subscription_count
    page.evaluate_async_script(<<~JS)
      const done = arguments[arguments.length - 1]
      const streamName = document.getElementById('notifications-stream').getAttribute('signed-stream-name')
      import('@hotwired/turbo-rails').then(async ({ cable }) => {
        const { subscriptions } = await cable.getConsumer()
        done(subscriptions.subscriptions.filter((subscription) => {
          return JSON.parse(subscription.identifier).signed_stream_name === streamName
        }).length)
      })
    JS
  end

  def search_from_header(query)
    find_search_field.fill_in(with: query)
    click_button('Search')
    find_current_filter(query, nil)
  end

  def refresh_with_morph
    # The refresh morphs away this attribute, which the new page doesn't have.
    page.execute_script("document.body.dataset.beforeRefresh = ''; Turbo.session.refresh(window.location.href)")
    expect(page).to have_no_css('body[data-before-refresh]')
  end

  it 'shows a broadcast toast once after searches on the search page, a refresh, and visits to other pages' do
    visit notifications_path
    search_from_header('Map')
    # Searching again on the search page morphs it.
    search_from_header('California')
    search_from_header('Oregon')
    refresh_with_morph
    click_link('Notifications')
    expect(page).to have_css('h1', text: 'Notifications')
    search_from_header('Map')
    search_from_header('California')

    expect(page).to have_css('#notifications-stream[connected]', count: 1, visible: :all)
    expect(notifications_subscription_count).to eq 1

    ToastBroadcaster.call(title: 'Your deposit is complete', user:, disappearing: false)

    expect(page).to have_toast('Your deposit is complete', count: 1)
  end
end
