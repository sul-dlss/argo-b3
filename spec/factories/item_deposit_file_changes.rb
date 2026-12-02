# frozen_string_literal: true

FactoryBot.define do
  factory :item_deposit_file_change do
    item_deposit_action
    sequence(:filepath) { |n| "file#{n}.txt" }
    change_type { :added }
  end
end
