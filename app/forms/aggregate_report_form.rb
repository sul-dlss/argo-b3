# frozen_string_literal: true

# Form object for choosing the source and sections of an aggregate report.
class AggregateReportForm < ApplicationForm
  # results (the last search) or all (all objects the user can read)
  attribute :source, :string, default: 'all'

  attribute :sections, array: true, default: -> { [] }
  normalizes :sections, with: ->(sections) { sections & AggregateReports::Sections::KEYS }
  validates :sections, presence: { message: 'Select at least one section.' }

  # The search whose objects the report covers.
  # @param source_search_form [ResultsSearchForm, nil] the search for "From last search" (see
  #   ApplicationController#set_source_search)
  # @return [ResultsSearchForm]
  def report_search_form(source_search_form:)
    return ResultsSearchForm.new unless source == 'results'

    (source_search_form || ResultsSearchForm.new).without(page: nil, sort: nil)
  end
end
