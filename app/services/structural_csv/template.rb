# frozen_string_literal: true

module StructuralCsv
  # Service for generating a structural metadata CSV template for a Multi-Item Deposit:
  # a row for each discovered file, pre-populated with the druid, filename, and mimetype, and with the rights from the
  # object's Object Access (as Contents::DefaultFileAccess gives them to files).
  class Template
    def self.as_csv(multi_item_deposit_action:)
      new(multi_item_deposit_action:).as_csv
    end

    # Yields a template row for each file of a Content.
    # @param content [Content]
    # @param rights [Hash<String, String>] rights_view, rights_download, and rights_location values for every row
    def self.content_rows(content:, rights: {})
      druid = DruidSupport.bare_druid_from(content.druid)
      content.content_file_binaries.path_order.each do |content_file_binary|
        values = { 'druid' => druid, 'filename' => content_file_binary.filepath,
                   'mimetype' => content_file_binary.mime_type, **rights }
        yield Export::HEADERS.map { |header| values[header] }
      end
    end

    # @param multi_item_deposit_action [MultiItemDepositAction]
    def initialize(multi_item_deposit_action:)
      @multi_item_deposit_action = multi_item_deposit_action
    end

    def as_csv
      CSV.generate(headers: true) do |csv|
        csv << Export::HEADERS
        rows do |row|
          csv << row
        end
      end
    end

    def rows(&)
      item_deposit_actions.each do |item_deposit_action|
        rights = rights_values(cocina_objects[item_deposit_action.druid])
        self.class.content_rows(content: item_deposit_action.content, rights:, &)
      end
    end

    private

    attr_reader :multi_item_deposit_action

    def item_deposit_actions
      @item_deposit_actions ||= multi_item_deposit_action.item_deposit_actions_with_content.to_a
    end

    # Read from DSA rather than Solr (which lags), since the values become the files' access.
    # @return [Hash<String, Cocina::Models::DRO>] by druid
    def cocina_objects
      @cocina_objects ||= Sdr::Repository.find_all(druids: item_deposit_actions.map(&:druid))
    end

    # The location is blank unless the access is location-based. An object not found has blank rights.
    def rights_values(cocina_object)
      return {} unless cocina_object

      access = Contents::DefaultFileAccess.new(access: cocina_object.access).attributes
      location = access[:location] if [access[:view], access[:download]].include?('location-based')
      { 'rights_view' => access[:view], 'rights_download' => access[:download], 'rights_location' => location }
    end
  end
end
