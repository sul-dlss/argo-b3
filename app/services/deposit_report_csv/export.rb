# frozen_string_literal: true

module DepositReportCsv
  # Service for generating the report of a submitted Multi-Item Deposit: a row for every MID Item Deposit, sorted as
  # the deposit page's Items table is, with its deposit status and its Discovery and File Check warnings (if any).
  # Unlike the table, it includes MID Item Deposits whose objects are not yet in Solr.
  class Export
    HEADERS = ['Druid', 'Folder', 'Content type', 'Number of files', 'Deposit type', 'Status', 'Discovery warnings',
               'File Check warnings'].freeze
    MESSAGE_SEPARATOR = '; '

    def self.as_csv(...)
      new(...).as_csv
    end

    # @param multi_item_deposit_action [MultiItemDepositAction]
    # @param item_statuses [Array<MultiItemDeposit::ObjectStatusPresentersBuilder::ItemStatus>] in display order
    def initialize(multi_item_deposit_action:, item_statuses:)
      @structure_results = MultiItemDeposit::StructureResults.new(multi_item_deposit_action:)
      @item_statuses = item_statuses
    end

    def as_csv
      CSV.generate do |csv|
        csv << HEADERS
        item_statuses.each { |item_status| csv << row_for(item_status) }
      end
    end

    private

    attr_reader :structure_results, :item_statuses

    def row_for(item_status)
      item_deposit_action = item_status.item_deposit_action
      [
        DruidSupport.bare_druid_from(item_deposit_action.druid),
        item_deposit_action.path,
        content_type_for(item_deposit_action),
        structure_results.file_count(item_deposit_action),
        I18n.t("multi_item_deposit.summary.deposit_types.#{item_deposit_action.deposit_type}"),
        status_for(item_status),
        # Blank rather than "" when there are no messages
        item_deposit_action.discovery_warnings.join(MESSAGE_SEPARATOR).presence,
        item_deposit_action.content_type_structure_warnings.join(MESSAGE_SEPARATOR).presence
      ]
    end

    def content_type_for(item_deposit_action)
      return if item_deposit_action.content_type.blank?

      ContentTypeSupport.display_name(item_deposit_action.content_type)
    end

    # As shown on the page (e.g., "Assembling..."); blank for an object not yet in Solr, which the page doesn't list.
    def status_for(item_status)
      return if item_status.status.nil?

      I18n.t("show.status.#{item_status.status}.heading")
    end
  end
end
