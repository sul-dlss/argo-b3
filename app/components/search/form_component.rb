# frozen_string_literal: true

module Search
  # Component for displaying the search form
  class FormComponent < ViewComponent::Base
    def initialize(current_search_form: nil, last_search_form: nil)
      @search_form = current_search_form || keyword_search_form_for(last_search_form)
      # Advanced expressions belong in their own input, rather than the global keyword bar.
      @search_form = ResultsSearchForm.new if @search_form.nil? || @search_form.advanced?
      super()
    end

    attr_reader :search_form

    def url
      url_for(search_form)
    end

    private

    # Only the last search's keyword query is carried into the bar. Its facets and sort would be
    # submitted as hidden fields that nothing in the bar shows, silently narrowing a new search.
    def keyword_search_form_for(last_search_form)
      return if last_search_form.nil? || last_search_form.advanced?

      ResultsSearchForm.new(query: last_search_form.query)
    end
  end
end
