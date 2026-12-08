# frozen_string_literal: true

module StructuralCsv
  # Validates the shelve value of a structural metadata CSV row against its publish and preserve values. Shelve must
  # match publish, unless shelve may differ from publish (see Contents::SeparateShelve), in which case a shelved file
  # must be published or preserved. Values that are not booleans are reported by Validator, so they are not compared.
  class ShelveValidator
    def self.call(...)
      new(...).call
    end

    # @param row [Row] a row of a CSV with a shelve column
    # @param separate_shelve [Boolean] whether shelve may differ from publish
    def initialize(row:, separate_shelve:)
      @row = row
      @separate_shelve = separate_shelve
    end

    # @return [Array<String>] the reasons the shelve value is not valid
    def call
      return shelve_matches_publish_errors unless separate_shelve
      return [] unless %w[shelve publish preserve].all? { |column| row.boolean?(column) }
      return [] unless shelve? && !row.boolean('publish') && !row.boolean('preserve')

      ["Value for \"shelve\" (\"#{row.value('shelve')}\") requires publish or preserve"]
    end

    private

    attr_reader :row, :separate_shelve

    def shelve?
      row.boolean('shelve')
    end

    def shelve_matches_publish_errors
      return [] unless %w[shelve publish].all? { |column| row.boolean?(column) }
      return [] if shelve? == row.boolean('publish')

      [[row.filename.presence, 'shelve must match publish'].compact.join(': ')]
    end
  end
end
