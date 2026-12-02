# frozen_string_literal: true

# Controller for the aggregate report: a profile of a set of objects (e.g., how many have each APO or collection).
#
# Generating a report redirects to the report's page, whose URL carries the report's search rather than its source,
# so the report can be bookmarked and shared. Each section loads in its own turbo frame.
class AggregateReportsController < ApplicationController
  # Reports don't require authorization; they cover only the objects the user can read.
  skip_verify_authorized

  before_action :set_from_last_search_cookie, only: %i[show create]
  before_action :set_aggregate_report_form, only: %i[show create]

  def show
    set_example_druids
    return if @aggregate_report_form.sections.empty?

    @report_search_form = report_search_form
    @object_count = Searchers::SearchCount.call(search_form: @report_search_form, user_scope: current_user_scope)
    set_druid_list
  end

  def create
    unless @aggregate_report_form.valid?
      set_example_druids
      return render :show, status: :unprocessable_content
    end

    search_form = @aggregate_report_form.report_search_form(last_search_form: @last_search_form)
    redirect_to aggregate_report_path(aggregate_report: @aggregate_report_form.attributes.slice('source', 'sections'),
                                      search: search_form.attributes, anchor: 'report'),
                status: :see_other
  end

  def section
    @section = AggregateReports::Sections.find(params.expect(:section))
    search_form = report_search_form
    user_scope = current_user_scope
    if @section == AggregateReports::Sections::TOTALS
      @totals = Searchers::AggregateReportTotals.call(search_form:, user_scope:)
    elsif @section == AggregateReports::Sections::RELEASE
      @rows = Searchers::AggregateReportRelease.call(search_form:, user_scope:)
    else
      @rows = Searchers::AggregateReportFacet.call(search_form:, facet_config: @section.facet_config, user_scope:)
    end
  end

  private

  # Without params (e.g., from the Reports menu), the report defaults to the last search, as the Druid report does.
  def set_aggregate_report_form
    form_params = AggregateReportForm.params_from(params)
    @aggregate_report_form = AggregateReportForm.new(form_params)
    @aggregate_report_form.source = 'results' if form_params.empty? && @last_search_form.present?
  end

  # The search is in its own param, so that its attributes don't collide with the report form's.
  def report_search_form
    ResultsSearchForm.new(ResultsSearchForm.params_from(params.fetch(:search, {})))
  end

  # The druid list is shown as it was entered, so that the report can be changed and generated again.
  def set_druid_list
    return unless @aggregate_report_form.druids_source?

    @druid_list = DruidList.find(@report_search_form.druid_list_ids.first)
    @aggregate_report_form.druid_list = @druid_list.druids.map { |druid| DruidSupport.bare_druid_from(druid) }
                                                   .join("\n")
  end

  def set_example_druids
    return if @last_search_form.blank?

    @example_druids = Searchers::DruidList.call(search_form: @last_search_form.without(:page),
                                                user_scope: current_user_scope, limit: 6)
  end
end
