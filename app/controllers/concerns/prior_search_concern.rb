# frozen_string_literal: true

# Concern for controllers that use a search the user made before this request, rather than the current search
# (@search_form): the user's last search (#set_from_last_search, e.g., for previous / next navigation on an object
# page), or the search that a bulk action or report form showed when opened (#source_search_form and
# #set_source_search), which may differ from the last search.
module PriorSearchConcern
  extend ActiveSupport::Concern

  private

  # Sets @last_search, @last_search_form and @total_results from the user's last search.
  # Note that this deliberately does not assign @search_form: the last search is not the current
  # search, and conflating them would let a stale last search silently override the current search.
  def set_from_last_search
    @last_search = current_user&.last_search
    return if @last_search.nil?

    @last_search_form = @last_search.to_search_form
    @total_results = @last_search.total_results
  end

  # Sets @source_search_form (see #source_search_form), with its @total_results, to show on a form.
  def set_source_search
    @source_search_form = source_search_form
    return if @source_search_form.blank?

    @total_results = Searchers::ItemCount.call(search_form: @source_search_form, user_scope: current_user_scope)
  end

  # The search that a bulk action or report form's "From last search" option runs on.
  # The form carries the search in hidden fields (the search param), so that submitting runs on the search the form
  # showed, even if the user has since searched again in another tab. The search param is given by a search page's
  # "Bulk actions" menu (its search, without its page) and by the form when submitted. Otherwise (e.g., opening the
  # form from the header's menu) it is the user's last search, which records the page it was on.
  # @return [ResultsSearchForm, nil]
  def source_search_form
    if params[:search].present?
      ResultsSearchForm.new(**ResultsSearchForm.params_from(params[:search]))
    else
      current_user.last_search&.to_search_form&.without(:page)
    end
  end
end
