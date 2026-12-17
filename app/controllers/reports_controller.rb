# frozen_string_literal: true

# Controller for reports
class ReportsController < ApplicationController
  # Sends report chunks to the client as they are received from Solr, rather than buffering the whole report.
  include ActionController::Live
  include PriorSearchConcern

  before_action :set_report_form, only: %i[download preview]

  # Reports don't require authorization.
  skip_verify_authorized

  # These are the categories of report fields.
  # Report fields are defined in Reports::Fields.
  # These groupings are used to render sections in the report form.
  FREQUENTLY_USED_FIELDS = [
    Reports::Fields::DRUID,
    Reports::Fields::PURL,
    Reports::Fields::TITLE,
    Reports::Fields::SOURCE_ID,
    Reports::Fields::COLLLECTION_TITLE,
    Reports::Fields::PROJECT,
    Reports::Fields::TAGS,
    Reports::Fields::PROCESSING_STATUS,
    Reports::Fields::RELEASED_TO,
    Reports::Fields::OBJECT_TYPE,
    Reports::Fields::CONTENT_TYPE,
    Reports::Fields::APO_TITLE,
    Reports::Fields::ACCESS_RIGHTS
  ].freeze

  DESCRIPTION_FIELDS = [
    Reports::Fields::AUTHORS,
    Reports::Fields::PUBLICATION_PLACE,
    Reports::Fields::PUBLISHER,
    Reports::Fields::PUBLICATION_CREATED_DATE,
    Reports::Fields::GENRE
  ].freeze

  HISTORY_FIELDS = [
    Reports::Fields::REGISTERED_DATE,
    Reports::Fields::ACCESSIONED_DATE,
    Reports::Fields::PUBLISHED_DATE,
    Reports::Fields::EMBARGO_RELEASE_DATE,
    Reports::Fields::REGISTERED_BY,
    Reports::Fields::VERSION,
    Reports::Fields::TICKETS,
    Reports::Fields::WORKFLOW_ERRORS
  ].freeze

  IDENTIFIERS_FIELDS = [
    Reports::Fields::CATALOG_RECORD_ID,
    Reports::Fields::BARCODES,
    Reports::Fields::APO_DRUID,
    Reports::Fields::COLLECTION_DRUID,
    Reports::Fields::DISSERTATION_ID,
    Reports::Fields::DOI
  ].freeze

  CONTENT_FIELDS = [
    Reports::Fields::FILE_COUNT,
    Reports::Fields::SHELVED_FILE_COUNT,
    Reports::Fields::RESOURCE_COUNT,
    Reports::Fields::CONSTITUENTS_COUNT,
    Reports::Fields::HUMAN_PRESERVED_SIZE,
    Reports::Fields::PRESERVATION_SIZE
  ].freeze

  # The number of rows shown in the report preview.
  PREVIEW_ROWS = 5

  def show
    @report_form = ReportForm.new(fields: FREQUENTLY_USED_FIELDS.map(&:field))
    set_source_search
    return if @source_search_form.blank?

    @report_form.source = 'results'
    @example_druids = Searchers::DruidList.call(search_form: @source_search_form, user_scope: current_user_scope,
                                                limit: 6)
  end

  def download
    add_report_response_headers

    generate_report(stream: response.stream)
  end

  def preview
    @csv = generate_report
  end

  private

  def report_params
    ReportForm.params_from(params)
  end

  def rows
    action_name == 'preview' ? PREVIEW_ROWS : 10_000_000
  end

  def add_report_response_headers
    response.headers['Cache-Control'] = 'no-cache'
    response.headers['Content-Type'] = 'text/csv'
    response.headers['Content-Disposition'] = 'attachment; filename="report.csv"'
    response.headers['Last-Modified'] = Time.now.utc.rfc2822 # HTTP requires GMT date/time
  end

  def generate_report(stream: nil)
    if @report_form.source == 'results'
      generate_report_from_last_search(stream:)
    else
      generate_report_from_druids(stream:)
    end
  end

  # The search the form carries, as on a bulk action form (see PriorSearchConcern#source_search_form).
  def generate_report_from_last_search(stream: nil)
    search_form = (source_search_form || ResultsSearchForm.new).without(:page)

    Searchers::Report.call(search_form:, fields: @report_form.fields, rows:, stream:,
                           user_scope: current_user_scope)
  end

  def generate_report_from_druids(stream: nil)
    druids = DruidSupport.parse_list(@report_form.druid_list)
    Searchers::ReportByDruid.call(druids:, fields: @report_form.fields, rows:, stream:,
                                  user_scope: current_user_scope)
  end

  def set_report_form
    @report_form = ReportForm.new(report_params)
  end
end
