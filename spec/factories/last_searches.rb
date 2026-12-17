# frozen_string_literal: true

FactoryBot.define do
  factory :last_search do
    search_form_attributes { ResultsSearchForm.new(query: 'test', page: 5).attributes }
    total_results { 10 }
    user
  end
end
