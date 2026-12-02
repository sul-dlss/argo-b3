# frozen_string_literal: true

class CreateDruidLists < ActiveRecord::Migration[8.1]
  def change
    # A list of druids that a search can be limited to (e.g., from an aggregate report's druid list),
    # so that the search's URL carries the list's id rather than the druids.
    create_table :druid_lists do |t|
      t.text :druids, array: true, null: false
      # Identifies the list's druids, so that the same list is stored once.
      t.string :digest, null: false, index: { unique: true }
      t.timestamps
    end
  end
end
