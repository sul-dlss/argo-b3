# frozen_string_literal: true

class AddFileCountToMultiItemDepositActions < ActiveRecord::Migration[8.1]
  def change
    add_column :multi_item_deposit_actions, :file_count, :integer
  end
end
