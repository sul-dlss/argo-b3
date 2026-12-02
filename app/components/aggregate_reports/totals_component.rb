# frozen_string_literal: true

module AggregateReports
  # Component for an aggregate report's totals: files, shelved files, and preserved size, as a row of boxes.
  class TotalsComponent < ApplicationComponent
    # @param totals [Searchers::AggregateReportTotals::Totals]
    def initialize(totals:)
      @totals = totals
      super()
    end

    # @return [Array<Array(String, String)>] the heading and value of each box
    def boxes
      [
        ['Total files', helpers.number_with_delimiter(@totals.file_count)],
        ['Total shelved files', helpers.number_with_delimiter(@totals.shelved_file_count)],
        ['Total preserved size', helpers.number_to_human_size(@totals.preserved_size)]
      ]
    end
  end
end
