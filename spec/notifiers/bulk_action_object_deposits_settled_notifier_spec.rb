# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BulkActionObjectDepositsSettledNotifier do
  include ActiveJob::TestHelper

  let(:bulk_action) do
    create(:bulk_action, action_type: 'redeposit', status: 'completed', description: 'Maps', settled_at: Time.current)
  end
  let(:user) { bulk_action.user }

  before do
    allow(Turbo::StreamsChannel).to receive(:broadcast_append_to)
    create(:tracked_deposit, druid: 'druid:bc123df4567', bulk_action:, process_errored_at: 1.minute.ago)
    create(:tracked_deposit, druid: 'druid:cd234fg5678', bulk_action:, process_errored_at: 1.minute.ago)
  end

  after { bulk_action.remove_output_directory! }

  # Delivers the toast and enqueues the email, without sending it.
  def notify(error_count)
    perform_enqueued_jobs(only: [Noticed::EventJob, DeliveryMethods::TurboToast]) do
      described_class.with(record: bulk_action, label: 'Redeposit', error_count:).deliver(user)
    end
  end

  def send_due_email
    perform_enqueued_jobs(only: Noticed::DeliveryMethods::Email)
  end

  it 'makes an error Notification about the Bulk Action, with delimited counts' do
    notify(1_100)

    notification = user.notifications.sole
    expect(notification.title).to eq('Bulk action object deposits finished with errors')
    expect(notification.detail).to eq('1,100 objects have errors.')
    expect(notification.text).to include('Objects deposited by Redeposit finished with errors in 1,100 objects.')
    expect(notification.subject_label).to eq('Redeposit (Maps)')
    expect(notification.subject_path).to eq("/bulk_actions/#{bulk_action.id}")
    expect(notification).to be_error
  end

  it 'enqueues the email for 10 minutes later' do
    notify(2)

    expect(Noticed::DeliveryMethods::Email).to have_been_enqueued.at(be_within(5.seconds).of(10.minutes.from_now))
  end

  context 'when the email is due' do
    before { notify(2) }

    it 'sends the email, listing the objects with errors, and records that a settled email has gone out' do
      expect { send_due_email }.to change(ActionMailer::Base.deliveries, :count).by(1)

      email = ActionMailer::Base.deliveries.last
      expect(email.to).to eq([user.email_address])
      expect(email.subject).to eq("Maps SDR bulk action #{bulk_action.id} object deposits finished with errors")
      body = Capybara.string(email.body.to_s)
      expect(body).to have_css(
        'p', text: "Your SDR bulk action #{bulk_action.id} (Redeposit: Maps) has finished depositing objects with " \
                   'errors in 2 objects.'
      )
      expect(body).to have_link('bc123df4567', href: %r{/objects/druid:bc123df4567\z})
      expect(body).to have_link('cd234fg5678')
      expect(bulk_action.reload.settled_email_sent_at).to be_present
    end

    it 'cancels the email if the Bulk Action Object Deposits are unsettled' do
      bulk_action.update!(settled_at: nil)

      expect { send_due_email }.not_to change(ActionMailer::Base.deliveries, :count)
      expect(bulk_action.reload.settled_email_sent_at).to be_nil
      expect(user.notifications.count).to eq(1)
    end

    it 'cancels the email if they have settled again since the Notification' do
      bulk_action.update!(settled_at: 1.second.from_now)

      expect { send_due_email }.not_to change(ActionMailer::Base.deliveries, :count)
    end

    it 'skips the email if the owner turned it off, but records it as gone out' do
      EmailOptOut.create!(user:, notifier_kind: 'bulk_action_object_deposits_settled_with_errors')

      expect { send_due_email }.not_to change(ActionMailer::Base.deliveries, :count)
      expect(bulk_action.reload.settled_email_sent_at).to be_present
    end
  end
end
