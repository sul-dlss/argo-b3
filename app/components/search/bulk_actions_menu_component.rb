# frozen_string_literal: true

module Search
  # Component for the "Bulk actions" menu on search results. Like the header's menu, it lists the bulk actions the
  # user may use, but only those that run on a list of druids, and each opens its form with this search, so the form
  # runs on it rather than on the last search. Sections with none are left out. It is not shown for an empty search.
  class BulkActionsMenuComponent < ApplicationComponent
    # The turbo frame that holds the menu in the workflow status view (see WorkflowGridController#bulk_actions_menu)
    WORKFLOW_GRID_FRAME_ID = 'workflow-grid-bulk-actions'

    # @param search_form [SearchForm] the search shown, in either view
    def initialize(search_form:)
      @search_form = search_form
      super()
    end

    attr_reader :search_form

    def render?
      search_form.present?
    end

    # @return [Hash{Symbol => Array<BulkActions::Config>}] the bulk action configs the user may use that take druids,
    #   by section, without the sections that have none
    def bulk_action_sections
      helpers.available_bulk_action_sections.transform_values { |configs| configs.select(&:takes_druids?) }
             .compact_blank
    end

    delegate :section_label, to: BulkActions

    # @return [String] the path to the bulk action's form, with this search
    def new_path(bulk_action_config)
      bulk_action_config.new_path(search: search_form.as(ResultsSearchForm).without(%i[page sort]).attributes)
    end
  end
end
