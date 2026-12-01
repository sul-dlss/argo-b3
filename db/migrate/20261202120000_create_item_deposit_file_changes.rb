# frozen_string_literal: true

class CreateItemDepositFileChanges < ActiveRecord::Migration[8.1]
  def change
    # Each file that checking files found an Item Deposit will add, delete, or update in its existing Item.
    create_table :item_deposit_file_changes do |t|
      t.references :item_deposit_action, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.string :filepath, null: false
      t.string :change_type, null: false
      # The values of ItemDepositFileChange's change_type enum, which insert_all! (as used to record them) doesn't check.
      t.check_constraint "change_type IN ('added', 'deleted', 'updated')", name: 'item_deposit_file_changes_change_type'
    end
    add_index :item_deposit_file_changes, %i[item_deposit_action_id filepath], unique: true,
                                                    name: 'index_item_deposit_file_changes_on_action_id_and_filepath'
  end
end
