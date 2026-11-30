# frozen_string_literal: true

class CreateTrackedDepositRecipients < ActiveRecord::Migration[8.1]
  def change
    # The additional recipients a depositing user chose to be notified about a Single-Object Deposit.
    create_table :tracked_deposit_recipients do |t|
      t.references :tracked_deposit, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :tracked_deposit_recipients, %i[tracked_deposit_id user_id], unique: true
  end
end
