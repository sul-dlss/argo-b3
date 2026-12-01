# frozen_string_literal: true

module FileChangesReportCsv
  # Service for generating the report of the files that a Multi-Item Deposit will add, delete, or update in its
  # existing Items, as found by checking files (structuring): the file changes table, with every file.
  class Export
    HEADER_KEYS = %i[druid file change_type].freeze

    def self.as_csv(multi_item_deposit_action:)
      new(multi_item_deposit_action:).as_csv
    end

    # @param multi_item_deposit_action [MultiItemDepositAction]
    def initialize(multi_item_deposit_action:)
      @structure_results = MultiItemDeposit::StructureResults.new(multi_item_deposit_action:)
    end

    def as_csv
      CSV.generate do |csv|
        csv << HEADER_KEYS.map { |key| I18n.t("multi_item_deposit.file_changes.headers.#{key}") }
        @structure_results.each_file_change do |file_change|
          csv << [DruidSupport.bare_druid_from(file_change.druid), file_change.filepath,
                  I18n.t("multi_item_deposit.file_changes.change_types.#{file_change.change_type}")]
        end
      end
    end
  end
end
