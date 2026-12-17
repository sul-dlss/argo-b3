# frozen_string_literal: true

class CreateMultiItemDepositRecipients < ActiveRecord::Migration[8.1]
  def change
    # The additional recipients a Multi-Item Deposit's owner chose at Deposit Initiation to be notified when it settles.
    create_table :multi_item_deposit_recipients do |t|
      t.references :multi_item_deposit_action, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :multi_item_deposit_recipients, %i[multi_item_deposit_action_id user_id], unique: true
  end
end
