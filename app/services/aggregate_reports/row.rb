# frozen_string_literal: true

module AggregateReports
  # One row of an aggregate report section: a value, the number of objects with it, and the search for those objects.
  # @!attribute label [String] the value as the search facets show it (e.g., "No value")
  # @!attribute count [Integer]
  # @!attribute search_form [ResultsSearchForm, nil] the search for exactly the objects counted, or nil when no single
  #   search can find them (see AggregateReports::ValueSearchForm)
  Row = Data.define(:label, :count, :search_form) do
    # Highest count first, with ties alphabetical.
    # @param rows [Array<Row>]
    # @return [Array<Row>]
    def self.sort(rows)
      rows.sort_by { |row| [-row.count, row.label.downcase] }
    end
  end
end
