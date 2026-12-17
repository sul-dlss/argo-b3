# frozen_string_literal: true

module Searchers
  # Searcher that counts the items matching a search.
  class ItemCount
    def self.call(...)
      new(...).call
    end

    # @param search_form [SearchForm]
    # @param user_scope [Permissions::UserScope] the permission scope of the requesting user
    def initialize(search_form:, user_scope:)
      @search_form = search_form
      @user_scope = user_scope
    end

    # @return [Integer] number of matching items
    def call
      solr_response.fetch('response').fetch('numFound')
    end

    private

    attr_reader :search_form, :user_scope

    def solr_response
      Search::SolrService.post(request: solr_request)
    end

    def solr_request
      Search::ItemQueryBuilder.call(search_form:, user_scope:).merge(rows: 0)
    end
  end
end
