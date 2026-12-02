# frozen_string_literal: true

module Searchers
  # Searcher that counts the objects matching a search.
  class SearchCount
    def self.call(...)
      new(...).call
    end

    # @param search_form [SearchForm]
    # @param user_scope [Permissions::UserScope] the permission scope of the requesting user
    def initialize(search_form:, user_scope:)
      @search_form = search_form
      @user_scope = user_scope
    end

    # @return [Integer]
    def call
      Search::SolrService.post(request: solr_request).dig('response', 'numFound')
    end

    private

    attr_reader :search_form, :user_scope

    def solr_request
      Search::ItemQueryBuilder.call(search_form:, user_scope:).merge(rows: 0)
    end
  end
end
