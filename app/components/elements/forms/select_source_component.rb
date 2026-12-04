# frozen_string_literal: true

module Elements
  module Forms
    # Component for selecting the source of items for a bulk action or report.
    class SelectSourceComponent < ApplicationComponent
      # @param search_form [SearchForm, nil] the search that the "From last search" option runs on: the user's last
      #   search, or a search page's search carried by the form; without one, the option is disabled
      # @param total_results [Integer, nil] the number of items the search matches
      # @param example_druids [Array<String>] druids from the search to show as examples
      # @param radio_action [String, nil] Stimulus action added to both radios after radio#toggle
      # @param druids_radio_data [Hash] extra data attributes for the druid list radio
      # @param druid_list_data [Hash] data attributes for the druid list textarea
      # @param sources [Array<String>] the sources offered: results (the last search), druids (a druid list),
      #   and all (all objects that the user can read)
      def initialize(form:, search_form: nil, total_results: nil, example_druids: [], # rubocop:disable Metrics/ParameterLists
                     label: 'Select source of items for bulk action',
                     radio_action: nil, druids_radio_data: {}, druid_list_data: {}, sources: %w[results druids])
        @form = form
        @search_form = search_form
        @total_results = total_results
        @example_druids = example_druids
        @label = label
        @radio_action = radio_action
        @druids_radio_data = druids_radio_data
        @druid_list_data = druid_list_data
        @sources = sources
        super()
      end

      attr_reader :form, :search_form, :total_results, :example_druids, :label, :druids_radio_data, :druid_list_data

      def source?(source)
        @sources.include?(source)
      end

      # Whether there is a search for the "From last search" option to run on (the user's last search, or a search
      # page's search carried by the form). The carried one may not be the last search.
      # @return [Boolean]
      def search?
        search_form.present?
      end

      def radio_data
        { radio_target: 'radio', action: ['radio#toggle', @radio_action].compact.join(' ') }
      end

      def example_druid_links
        links = example_druids.map { |druid| link_to(DruidSupport.bare_druid_from(druid), object_path(druid)) }
        ellipsis = total_results.to_i > example_druids.size ? '...' : ''
        safe_join(links, ', ') + ellipsis
      end
    end
  end
end
