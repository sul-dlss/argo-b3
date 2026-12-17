# frozen_string_literal: true

module Search
  # Builds the query parts (q, fq) of a Solr request for items
  class ItemQueryBuilder
    include Search::Fields

    def self.call(...)
      new(...).call
    end

    # @param search_form [SearchForm]
    # @param user_scope [Permissions::UserScope] the permission scope of the requesting user
    def initialize(search_form:, user_scope:)
      @search_form = search_form
      @user_scope = user_scope
    end

    # @return [Hash] parts of Solr request
    def call
      # Note that this will override values specified in solrconfig.xml
      {
        q: search_form.query,
        fq: (filter_queries + [permission_filter]).compact,
        debugQuery: search_form.debug,
        qf: query_fields,
        'q.alt': '*:*',
        # Date math rounding (e.g., NOW/DAY) is in Pacific time.
        TZ: Constants::SOLR_TIME_ZONE
      }.merge(search_form.solr_query_parameters).compact_blank
    end

    private

    attr_reader :search_form, :user_scope

    def permission_filter
      PermissionFilter.call(user_scope:)
    end

    def filter_queries
      [multi_item_deposit_filter_query].tap do |queries|
        Search::Facets::ALL.each do |facet_config|
          if facet_config.dynamic_facet.present?
            queries << dynamic_facet_filter_query(facet_config:)
            queries << dynamic_facet_exclude_query(facet_config:) if facet_config.exclude_form_field.present?
          else
            queries.concat(value_facet_filter_queries(facet_config:))
          end
        end
      end.compact
    end

    # @param facet_config [Search::Facets::Config] a value (i.e., not dynamic) facet
    # @return [Array<String, nil>] the filter queries for the selected, excluded, and year range values
    def value_facet_filter_queries(facet_config:)
      [facet_filter_query(facet_config:)].tap do |queries|
        queries << facet_filter_query(facet_config:, exclude: true) if facet_config.exclude_form_field.present?
        queries << year_range_filter_query if facet_config.year_range
      end
    end

    # The terms parser is not subject to the boolean clause limit, so it handles large Multi-Item Deposits.
    def multi_item_deposit_filter_query
      return if search_form.multi_item_deposit_action_ids.blank?

      druids = ItemDepositAction.where(multi_item_deposit_action_id: search_form.multi_item_deposit_action_ids)
                                .distinct.pluck(:druid)
      return "-#{ID}:[* TO *]" if druids.empty?

      "{!terms f=#{ID}}#{druids.join(',')}"
    end

    # Construct a facet filter query for the given form field and Solr field for value facets.
    # @param facet_config [Search::Facets::Config]
    # @param exclude [Boolean] whether to negate the query
    def facet_filter_query(facet_config:, exclude: false)
      form_field = exclude ? facet_config.exclude_form_field : facet_config.form_field
      return if search_form.send(form_field).blank?

      # Excluded values are always ORed, so that objects with any of them are removed.
      operator = exclude ? :or : search_form.operator_for(facet_config)
      query = "#{'-' if exclude}#{value_query(facet_config:, values: search_form.send(form_field), operator:)}"
      # Tagging is used to exclude the filter from the facet counts.
      # This is used for :or facets (so that all values for the facet are returned) and for exclusion filters
      # (so that excluded values are still returned).
      # See https://solr.apache.org/guide/8_11/faceting.html#tagging-and-excluding-filters
      exclude || operator == :or ? "{!tag=#{facet_config.field}}#{query}" : query
    end

    # @param facet_config [Search::Facets::Config]
    # @param values [Array<String>] the selected facet values, possibly including Search::Facets::MISSING_VALUE
    # @param operator [Symbol] :and or :or
    # @return [String] the query matching the values
    def value_query(facet_config:, values:, operator:)
      field = facet_config.field
      missing_values, terms = values.partition { |value| Search::Facets.missing_value?(value) }
      queries = []
      queries << "#{field}:(#{join_values(terms, operator:)})" if terms.any?
      queries << "(*:* -#{field}:#{Search::Queries::ALL})" if missing_values.any?
      return queries.first if queries.one?

      "(#{queries.join(" #{operator.upcase} ")})"
    end

    # @param values [Array<String>] the selected facet values
    # @param operator [Symbol] :and or :or
    # @return [String] the quoted and escaped values joined with the operator
    def join_values(values, operator:)
      values.map { |value| "\"#{RSolr.solr_escape(value)}\"" }.join(" #{operator.upcase} ")
    end

    # Construct a facet filter query for the given dynamic facet configuration.
    # @param facet_config [Search::Facets::Config]
    def dynamic_facet_filter_query(facet_config:)
      # Unknown values (e.g., from a bookmarked URL with a retired value) are ignored.
      query_parts = search_form.send(facet_config.form_field).filter_map do |value|
        query = facet_config.dynamic_facet[value.to_sym]
        "(#{query})" if query
      end
      date_range_query_part = date_range_query_part(facet_config:)
      query_parts << date_range_query_part if date_range_query_part.present?
      return if query_parts.empty?

      query_parts.compact.join(' AND ')
    end

    # Construct a filter query removing objects that match any excluded value of the dynamic facet.
    # Tagged with the form field so that the facet's counts ignore it (see DynamicFacetBuilder),
    # as for the exclusion filters of value facets.
    # @param facet_config [Search::Facets::Config]
    def dynamic_facet_exclude_query(facet_config:)
      queries = search_form.send(facet_config.exclude_form_field).filter_map do |value|
        query = facet_config.dynamic_facet[value.to_sym]
        "(#{query})" if query
      end
      return if queries.empty?

      "{!tag=#{facet_config.form_field}}-(#{queries.join(' OR ')})"
    end

    def date_range_query_part(facet_config:)
      date_from = search_form.send(facet_config.date_from_form_field) if facet_config.date_from_form_field
      date_to = search_form.send(facet_config.date_to_form_field) if facet_config.date_to_form_field
      return if date_from.blank? && date_to.blank?

      "#{facet_config.field}:#{pacific_days_range(date_from:, date_to:)}"
    end

    # Whole Pacific days, both included: from midnight Pacific on date_from up to (but not including) midnight Pacific
    # on the day after date_to, as for the presets (which round in Pacific time).
    # @param date_from [Date, nil] nil for no lower bound
    # @param date_to [Date, nil] nil for no upper bound
    # @return [String] a Solr range
    def pacific_days_range(date_from:, date_to:)
      from_part = date_from.present? ? solr_time(date_from) : '*'
      to_part = date_to.present? ? "#{solr_time(date_to.next_day)}}" : '*]'
      "[#{from_part} TO #{to_part}"
    end

    # @param date [Date]
    # @return [String] midnight Pacific on the date, as a Solr UTC time
    def solr_time(date)
      date.in_time_zone(Constants::TIME_ZONE).utc.iso8601
    end

    # Filter query for the Year facet's year range.
    def year_range_filter_query
      year_from = search_form.dates_from
      year_to = search_form.dates_to
      return if year_from.nil? && year_to.nil?

      "#{PUBLICATION_YEAR}:[#{year_from || '*'} TO #{year_to || '*'}]"
    end

    def query_fields # rubocop:disable Metrics/MethodLength
      %W[
        main_title_text_anchored_im^100
        main_title_text_unstemmed_im^50
        main_title_tenim^10
        full_title_unstemmed_im^10
        full_title_tenim^5
        additional_titles_unstemmed_im^5
        additional_titles_tenim^3
        author_text_nostem_im^3
        contributor_text_nostem_im
        subject_topic_tesim^2
        tag_text_unstemmed_im
        originInfo_place_placeTerm_tesim
        originInfo_publisher_tesim
        content_type_ssimdv
        sw_resource_type_ssimdv
        object_type_ssim
        descriptive_text_nostem_i
        descriptive_tiv
        descriptive_teiv
        access_text_unstemmed_im^0.2
        access_tenim^0.1
        collection_title_tesim
        #{ID}
        druid_bare_ssi
        druid_prefixed_ssi
        identifier_ssim
        identifier_tesim
        barcode_id_ssimdv
        folio_instance_hrid_ssim
        source_id_text_nostem_i^3
        source_id_ssi
        previous_ils_ids_ssim
        doi_ssimdv
        contributor_orcids_ssimdv
      ].join(' ')
    end
  end
end
