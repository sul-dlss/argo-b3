# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DepositCompleteNotifier do
  include ActiveJob::TestHelper

  let(:user) { create(:user, name: 'Jane Stanford') }
  let(:recipient) { create(:user) }
  let(:toast_html) { [] }

  before do
    allow(Turbo::StreamsChannel).to receive(:broadcast_append_to) do |*_args, html:, **|
      toast_html << Capybara.string(html)
    end

    perform_enqueued_jobs do
      described_class.with(druid: 'druid:bc123df4567', version: 3, title: 'The Gettysburg Address',
                           depositor_id: user.id, depositor_name: 'Jane Stanford')
                     .deliver([user, recipient])
    end
  end

  it 'records a notification about the item for the depositing user' do
    notification = user.notifications.sole
    expect(notification.record).to be_nil
    expect(notification.title).to eq('Deposit complete')
    expect(notification.subject_label).to eq('The Gettysburg Address (bc123df4567)')
    expect(notification.subject_path).to eq('/objects/druid:bc123df4567')
    expect(notification.detail).to eq('Version 3 was deposited.')
    expect(notification).not_to be_error
  end

  it 'records the same notification for the additional recipient' do
    expect(recipient.notifications.sole).to have_attributes(title: 'Deposit complete',
                                                            subject_label: 'The Gettysburg Address (bc123df4567)')
  end

  it 'broadcasts a disappearing toast linking to the item' do
    expect(toast_html.size).to eq(2)
    toast = toast_html.first
    expect(toast).to have_css('.toast', text: 'Deposit complete')
    expect(toast).to have_css('.toast-disappear')
    expect(toast).to have_link('Version 3 of The Gettysburg Address (bc123df4567) was deposited.',
                               href: "/objects/druid:bc123df4567?notification=#{user.notifications.sole.id}")
  end

  it 'emails only the additional recipient, immediately, naming the depositing user' do
    email = ActionMailer::Base.deliveries.sole
    expect(email.to).to eq([recipient.email_address])
    expect(email.from).to eq(['no-reply@sdr.stanford.edu'])
    expect(email.subject).to eq('SDR deposit complete: “The Gettysburg Address”')
    url = "http://example.com/objects/druid:bc123df4567?notification=#{recipient.notifications.sole.id}"
    html = Capybara.string(email.body.to_s)
    expect(html).to have_css('p', text: 'Jane Stanford added you as a recipient of notifications about their ' \
                                        'deposit. Version 3 of item “The Gettysburg Address” with druid ' \
                                        "bc123df4567 has been deposited. View details in Argo at #{url}.")
    expect(html).to have_link(url, href: url)
    expect(html).to have_css('p', text: "please contact the SDR team at #{Settings.support_email}.")
  end

  context 'when the additional recipient turned off Deposit complete emails' do
    let(:recipient) { create(:user).tap { EmailOptOut.create!(user: it, notifier_kind: 'deposit_complete') } }

    it 'does not email them, still notifying them' do
      expect(ActionMailer::Base.deliveries).to be_empty
      expect(recipient.notifications.count).to eq(1)
    end
  end
end
