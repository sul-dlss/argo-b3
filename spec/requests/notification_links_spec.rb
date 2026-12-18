# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Following a link from a Notification' do
  let(:druid) { 'druid:bc123df4567' }
  # A user without permission to view the object.
  let(:user) { create(:user) }
  let(:depositor) { create(:user, name: 'Jane Stanford') }
  let(:notification) do
    DepositCompleteNotifier.with(druid:, version: 2, title: 'The Gettysburg Address', depositor_id: depositor.id,
                                 depositor_name: 'Jane Stanford')
                           .deliver([depositor, user]).notifications.find_by!(recipient: user)
  end

  before do
    allow(Sdr::Repository).to receive_messages(
      lock: 'druid:bc123df4567=abc123',
      find: build(:dro_with_metadata, id: druid),
      find_solr: { Search::Fields::ID => druid, Search::Fields::TITLE => 'The Gettysburg Address',
                   Search::Fields::OBJECT_TYPES => ['item'] }
    )
    sign_in(user)
  end

  context "when the recipient can't view the linked page" do
    it 'redirects to the dashboard, saying what the Notification was about' do
      get "/objects/#{druid}", params: { notification: notification.id }

      expect(response).to redirect_to(root_path)
      expect(flash[:danger]).to eq('You were notified about The Gettysburg Address (bc123df4567), but you ' \
                                   "don't have permission to view it. Contact SDR support for access.")
    end
  end

  context "when the marker names another user's Notification" do
    let(:notification) do
      DepositCompleteNotifier.with(druid:, version: 2, title: 'The Gettysburg Address', depositor_id: depositor.id,
                                   depositor_name: 'Jane Stanford')
                             .deliver(depositor).notifications.sole
    end

    it 'redirects to the dashboard with the usual alert' do
      get "/objects/#{druid}", params: { notification: notification.id }

      expect(response).to redirect_to(root_path)
      expect(flash[:danger]).to eq('You are not authorized to perform the requested action.')
    end
  end

  context 'when the Notification is about a Multi-Item Deposit' do
    let(:multi_item_deposit_action) { create(:multi_item_deposit_action, user: depositor) }
    let(:notification) do
      MultiItemDepositSettledNotifier.with(record: multi_item_deposit_action, name: multi_item_deposit_action.name,
                                           error_count: 0, item_deposit_count: 1)
                                     .deliver(user).notifications.sole
    end

    it "says what the Notification was about, since being notified doesn't grant access" do
      get "/multi_item_deposit_actions/#{multi_item_deposit_action.id}", params: { notification: notification.id }

      expect(response).to redirect_to(root_path)
      expect(flash[:danger]).to eq("You were notified about #{multi_item_deposit_action.name}, but you don't have " \
                                   'permission to view it. Contact SDR support for access.')
    end
  end
end
