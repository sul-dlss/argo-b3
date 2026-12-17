# frozen_string_literal: true

module AggregateReports
  # The sections that an aggregate report can include, in display order.
  # A facet section counts the objects with each value of its facet's field; the release and totals sections
  # are computed by their own searchers.
  module Sections
    # @!attribute key [String] identifies the section in params and routes
    # @!attribute label [String] the section's checkbox label and heading
    # @!attribute facet_config [Search::Facets::Config, nil] the facet whose values are counted, for a facet section
    Config = Data.define(:key, :label, :facet_config) do
      # The id of the turbo frame that the section loads in.
      def frame_id = "aggregate-report-#{key}"
    end

    RELEASE = Config.new(key: 'release', label: 'Release', facet_config: nil)
    TOTALS = Config.new(key: 'totals', label: 'Totals', facet_config: nil)

    ALL = [
      Config.new(key: 'apo', label: 'APO', facet_config: Search::Facets::ADMIN_POLICIES),
      Config.new(key: 'collection', label: 'Collection', facet_config: Search::Facets::COLLECTIONS),
      Config.new(key: 'status', label: 'Status', facet_config: Search::Facets::PROCESSING_STATUSES),
      Config.new(key: 'content_type', label: 'Content type', facet_config: Search::Facets::CONTENT_TYPES),
      Config.new(key: 'object_type', label: 'Object type', facet_config: Search::Facets::OBJECT_TYPES),
      Config.new(key: 'mimetype', label: 'MIME type', facet_config: Search::Facets::MIMETYPES),
      Config.new(key: 'rights', label: 'Access Rights', facet_config: Search::Facets::ACCESS_RIGHTS),
      Config.new(key: 'license', label: 'License', facet_config: Search::Facets::LICENSES),
      RELEASE,
      TOTALS
    ].freeze

    KEYS = ALL.map(&:key).freeze

    # @param keys [Array<String>]
    # @return [Array<Config>] the sections with the keys, in display order; unknown keys are ignored
    def self.for(keys)
      ALL.select { |section| keys.include?(section.key) }
    end

    # @param key [String]
    # @return [Config]
    def self.find(key)
      ALL.find { |section| section.key == key }
    end
  end
end
