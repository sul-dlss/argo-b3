# frozen_string_literal: true

module AggregateReports
  # Component for an aggregate report: its object count, source, and a turbo frame per section,
  # so that each section loads separately (some sections, e.g., collections, may be slow).
  class ReportComponent < ApplicationComponent
    # @param sections [Array<AggregateReports::Sections::Config>]
    # @param search_form [ResultsSearchForm] the report's search
    # @param source [String] the report form's source (results, druids, or all)
    # @param object_count [Integer] the number of objects matching the report's search
    def initialize(sections:, search_form:, source:, object_count:)
      @sections = sections
      @search_form = search_form
      @source = source
      @object_count = object_count
      super()
    end

    attr_reader :sections, :search_form

    def heading
      "Report for #{helpers.number_with_delimiter(@object_count)} #{'object'.pluralize(@object_count)}"
    end

    # A druid list's search describes the list (e.g., "Druid list of 3 druids").
    def source_description
      case @source
      when 'results'
        "Last search: #{search_form}"
      when 'druids'
        search_form.to_s
      else
        'All objects'
      end
    end

    def section_path(section)
      helpers.section_aggregate_report_path(section.key, search: search_form.attributes)
    end
  end
end
