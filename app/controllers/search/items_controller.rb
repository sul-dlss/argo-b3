# frozen_string_literal: true

module Search
  # Controller for item searches
  class ItemsController < SearchApplicationController
    include TurboFrameOnlyConcern

    layout false

    def index
      @results = Searchers::Item.call(search_form: @search_form, user_scope: current_user_scope)
      @pinned_object_druids = PinnedObject.where(user: current_user, druid: @results.map(&:druid)).pluck(:druid).to_set
      record_last_search
    end

    # Retrieve some facets in a separate request to allow the main search to load faster.
    def secondary_facets
      @results = Searchers::SecondaryFacet.call(search_form: @search_form, user_scope: current_user_scope)
    end

    private

    def record_last_search
      if @search_form.blank?
        current_user.last_search&.destroy
      else
        LastSearch.record(user: current_user, search_form: @search_form, total_results: @results.total_results)
      end
    end
  end
end
