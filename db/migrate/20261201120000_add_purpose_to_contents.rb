# frozen_string_literal: true

class AddPurposeToContents < ActiveRecord::Migration[8.1]
  # Manage files, each Multi-Item Deposit, and the Import structural metadata bulk action each have their own mutable
  # Content for an object, so only manage files' mutable Content and the immutable Content are unique for a lock.
  # Existing Contents become manage files', including those of Multi-Item Deposits that have not been submitted.
  def change
    add_column :contents, :purpose, :string, null: false, default: 'manage_files'
    remove_index :contents, %i[druid lock immutable], unique: true
    add_index :contents, %i[druid lock immutable]
    add_index :contents, %i[druid lock], unique: true, where: 'immutable', name: 'index_contents_on_druid_and_lock_immutable'
    add_index :contents, %i[druid lock], unique: true, where: "NOT immutable AND purpose = 'manage_files'",
                                         name: 'index_contents_on_druid_and_lock_manage_files'
  end
end
