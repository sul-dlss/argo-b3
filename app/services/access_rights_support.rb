# frozen_string_literal: true

# Methods for determining the valid combinations of view, download, and location access rights,
# and for their labels and select options.
class AccessRightsSupport
  # In the order they are offered.
  VIEW_RIGHTS = %w[world dark citation-only stanford location-based].freeze
  # The view rights a file may have (citation-only is only for objects).
  FILE_VIEW_RIGHTS = (VIEW_RIGHTS - ['citation-only']).freeze
  DOWNLOAD_RIGHTS = %w[world stanford location-based none].freeze

  # @param citation_only [Boolean] false to exclude the citation-only option (e.g., for files)
  # @return [Array<Array(String, String)>] label and value pairs for a view select
  def self.view_options(citation_only:)
    view_rights = citation_only ? VIEW_RIGHTS : FILE_VIEW_RIGHTS
    view_rights.map { |view_right| [view_or_download_label(view_right), view_right] }
  end

  # @return [Array<Array(String, String)>] label and value pairs for a download select
  def self.download_options
    DOWNLOAD_RIGHTS.map { |download_right| [view_or_download_label(download_right), download_right] }
  end

  # @return [Array<Array(String, String)>] label and value pairs for a location select
  def self.location_options
    Constants::ACCESS_LOCATIONS.map { |location| [location_label(location), location] }
  end

  # @param view_or_download_right [String] e.g., 'citation-only'
  # @return [String] the label for a view or download right, e.g., 'Citation Only'
  def self.view_or_download_label(view_or_download_right)
    view_or_download_right.titleize
  end

  # @param location [String] e.g., 'spec'
  # @return [String] the label for a location, e.g., 'Special collections'
  def self.location_label(location)
    I18n.t("access.locations.#{location}")
  end

  def self.dark?(view:, download:, location:)
    match?(view:, download:, location:, allowed_views: 'dark', allowed_downloads: 'none')
  end

  def self.citation_only?(view:, download:, location:)
    match?(view:, download:, location:, allowed_views: 'citation-only', allowed_downloads: 'none')
  end

  def self.location_based?(view:, download:, location:)
    match?(view:, download:, location:, allowed_views: 'location-based', allowed_downloads: %w[location-based none],
           allowed_locations: Constants::ACCESS_LOCATIONS)
  end

  def self.location_based_download?(view:, download:, location:)
    match?(view:, download:, location:, allowed_views: %w[stanford world], allowed_downloads: 'location-based',
           allowed_locations: Constants::ACCESS_LOCATIONS)
  end

  def self.stanford?(view:, download:, location:)
    match?(view:, download:, location:, allowed_views: 'stanford', allowed_downloads: %w[stanford none])
  end

  def self.world?(view:, download:, location:)
    match?(view:, download:, location:, allowed_views: 'world', allowed_downloads: %w[world stanford none])
  end

  # @param citation_only [Boolean] false if citation-only access is not allowed (e.g., for files)
  # @return [Boolean] true if the combination of access rights is valid
  def self.valid?(view:, download:, location:, citation_only: true)
    return true if citation_only && citation_only?(view:, download:, location:)

    %i[dark? location_based? location_based_download? stanford? world?].any? do |access_method|
      public_send(access_method, view:, download:, location:)
    end
  end

  # Location must be nil unless allowed_locations are provided.
  def self.match?(view:, download:, location:, allowed_views:, allowed_downloads:, allowed_locations: [nil]) # rubocop:disable Metrics/ParameterLists
    Array(allowed_views).include?(view) &&
      Array(allowed_downloads).include?(download) &&
      Array(allowed_locations).include?(location)
  end
  private_class_method :match?
end
