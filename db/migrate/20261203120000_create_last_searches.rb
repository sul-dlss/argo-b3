# frozen_string_literal: true

class CreateLastSearches < ActiveRecord::Migration[8.1]
  def change
    # Each user's most recent item search, for previous / next navigation and "last search" sources.
    create_table :last_searches do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.jsonb :search_form_attributes, null: false
      t.integer :total_results, null: false
      t.integer :search_position
      t.string :search_position_druid
      t.timestamps
    end
  end
end
