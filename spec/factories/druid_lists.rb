# frozen_string_literal: true

FactoryBot.define do
  factory :druid_list do
    druids { ['druid:bc123df4567', 'druid:cd234fg5678'] }
    sequence(:digest) { |n| "digest#{n}" }
  end
end
