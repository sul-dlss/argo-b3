# frozen_string_literal: true

module AggregateReports
  # Component for an aggregate report section's table of values and object counts,
  # each value linking to a search for the objects counted.
  class ValuesTableComponent < ApplicationComponent
    # @param section [AggregateReports::Sections::Config]
    # @param rows [Array<AggregateReports::Row>] in display order
    def initialize(section:, rows:)
      @section = section
      @rows = rows
      super()
    end

    attr_reader :section, :rows

    def values_for(row)
      label = row.search_form ? link_to(row.label, url_for(row.search_form)) : row.label
      [label, helpers.number_with_delimiter(row.count)]
    end

    # Explains values shown without a link (see AggregateReports::ValueSearchForm).
    def unlinked_values?
      rows.any? { |row| row.search_form.nil? }
    end
  end
end
