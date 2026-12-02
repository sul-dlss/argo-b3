# frozen_string_literal: true

module DepositReportCsv
  # Service for generating the report of a Submitted Multi-Item Deposit: a row for every MID Item Deposit, in
  # manifest order, with its deposit status (as shown on the deposit's page) and its Discovery and File Check warnings.
  class Export
    HEADER_KEYS = %i[druid folder content_type file_count deposit_type status discovery_warnings
                     file_check_warnings].freeze
    MESSAGE_SEPARATOR = '; '

    def self.as_csv(...)
      new(...).as_csv
    end

    # @param multi_item_deposit_action [MultiItemDepositAction]
    # @param object_status_presenters [Array<ObjectStatusPresenter>] the MID Item Deposits' objects, omitting any
    #   without a Solr doc (see MultiItemDeposit::ObjectStatusPresentersBuilder)
    def initialize(multi_item_deposit_action:, object_status_presenters:)
      @structure_results = MultiItemDeposit::StructureResults.new(multi_item_deposit_action:)
      @item_deposit_actions = multi_item_deposit_action.item_deposit_actions.sort_by(&:manifest_line_number)
      @statuses_by_druid = object_status_presenters.to_h { |presenter| [presenter.druid, presenter.status] }
    end

    def as_csv
      CSV.generate do |csv|
        csv << HEADER_KEYS.map { |key| I18n.t("multi_item_deposit.deposit_status.report_headers.#{key}") }
        item_deposit_actions.each { |item_deposit_action| csv << row_for(item_deposit_action) }
      end
    end

    private

    attr_reader :structure_results, :item_deposit_actions, :statuses_by_druid

    def row_for(item_deposit_action)
      [
        DruidSupport.bare_druid_from(item_deposit_action.druid),
        item_deposit_action.path,
        ContentTypeSupport.display_name(item_deposit_action.content_type),
        file_count_for(item_deposit_action),
        I18n.t("multi_item_deposit.summary.deposit_types.#{item_deposit_action.deposit_type}"),
        status_for(item_deposit_action),
        # Blank rather than "" when there are no messages
        item_deposit_action.discovery_warnings.join(MESSAGE_SEPARATOR).presence,
        item_deposit_action.content_type_structure_warnings.join(MESSAGE_SEPARATOR).presence
      ]
    end

    # Blank when the MID Item Deposit's Content has since been removed (e.g., by ContentCleanupJob)
    def file_count_for(item_deposit_action)
      structure_results.file_count(item_deposit_action) if item_deposit_action.content_id
    end

    # The label shown by Show::StatusLabelComponent; blank for an object not yet in Solr, which the page doesn't list.
    def status_for(item_deposit_action)
      status = statuses_by_druid[item_deposit_action.druid]
      I18n.t("show.status.#{status}.heading") if status
    end
  end
end
