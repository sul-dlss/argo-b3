# frozen_string_literal: true

class AddSettlingToBulkActions < ActiveRecord::Migration[8.1]
  def change
    # A Bulk Action Object Deposit's Tracked Deposit counts toward its Bulk Action's settled Notification.
    add_reference :tracked_deposits, :bulk_action, foreign_key: { on_delete: :cascade }
    # When the Bulk Action's Bulk Action Object Deposits last settled; nil while they are unsettled.
    add_column :bulk_actions, :settled_at, :datetime
    # When a settled email went out; after that, settling no longer notifies.
    add_column :bulk_actions, :settled_email_sent_at, :datetime
  end
end
