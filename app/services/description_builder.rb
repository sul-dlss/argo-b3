# frozen_string_literal: true

# Merges submitted form params into an existing Cocina description hash,
# preserving fields not yet exposed by the editor.
# Proof of concept for the field-based description editor (see the Description tab of the item edit form).
class DescriptionBuilder
  # Raised when an entry edited as JSON is not valid JSON.
  class InvalidJsonError < StandardError; end

  # The params submitted by the description field editor, for `permit`.
  PERMITTED_PARAMS = {
    title: [:value, :type, :_raw_json, :_original, { struct_parts: %i[value type] }],
    note: %i[value type _raw_json _original],
    language: %i[code value _raw_json _original],
    contributor: %i[_raw_json _original name_value life_dates type primary role_value],
    subject: [:_raw_json, :_original, :value, :type, :source_code, :_struct_original, { struct_parts: %i[value type] }],
    form: %i[_raw_json _original value type source_code],
    event: %i[_raw_json _original date_value date_start_value date_end_value type place_value publisher_value],
    related_resource: %i[_raw_json _original title_value type url],
    access: { physical_location: %i[value type _original], access_contact: %i[value type _original] }
  }.freeze
  def initialize(existing_description:)
    @existing = existing_description
  end

  # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
  def build(submitted)
    titles = entries(submitted[:title])&.filter_map { |t| build_title(t) }
    notes = entries(submitted[:note])&.filter_map { |n| build_note(n) }
    languages = entries(submitted[:language])&.filter_map { |l| build_language(l) }
    contributors = entries(submitted[:contributor])&.filter_map { |c| build_contributor(c) }
    subjects = entries(submitted[:subject])&.filter_map { |s| build_subject(s) }
    forms = entries(submitted[:form])&.filter_map { |f| build_form(f) }
    events = entries(submitted[:event])&.filter_map { |e| build_event(e) }
    related_resources = entries(submitted[:related_resource])&.filter_map { |r| build_related_resource(r) }
    access = build_access(submitted[:access])

    # The editor renders every section pre-populated with all existing items, so the
    # submitted form is the authoritative state for these fields. An empty section means
    # the user deleted all its items, so fall through to nil (compact drops the key) rather
    # than restoring @existing. Unexposed fields are preserved by merging into @existing.
    @existing.merge(
      title: titles.presence,
      note: notes.presence,
      language: languages.presence,
      contributor: contributors.presence,
      subject: subjects.presence,
      form: forms.presence,
      event: events.presence,
      relatedResource: related_resources.presence,
      access:
    ).compact
  end
  # rubocop:enable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity

  private

  # The editor indexes each entry's fields (e.g., title[<index>][value]), which arrive as a hash by index.
  # @return [Array<Hash>, nil] the entries, in the order submitted
  def entries(submitted)
    submitted.is_a?(Hash) ? submitted.values : submitted
  end

  def build_note(params)
    return parse_raw_json(params[:_raw_json]) if params[:_raw_json].present?
    return nil if params[:value].blank?

    merge_onto_original(params, value: params[:value], type: params[:type])
  end

  def build_language(params)
    return parse_raw_json(params[:_raw_json]) if params[:_raw_json].present?
    return nil if params[:code].blank?

    merge_onto_original(params, code: params[:code], value: params[:value])
  end

  def build_title(params)
    return parse_raw_json(params[:_raw_json]) if params[:_raw_json].present?

    if params[:struct_parts].present?
      build_structured_title(params)
    else
      return nil if params[:value].blank?

      merge_onto_original(params, value: params[:value], type: params[:type])
    end
  end

  def build_structured_title(params)
    base = params[:_original].present? ? (safe_parse_json(params[:_original]) || {}) : {}
    parts = params[:struct_parts].filter_map { |p| compact_entry(p, required: :value) }
    return nil if parts.empty?

    result = base.merge(structuredValue: parts)
    params[:type].present? ? result[:type] = params[:type] : result.delete(:type)
    result
  end

  # rubocop:disable Metrics/AbcSize
  def build_contributor(params)
    return parse_raw_json(params[:_raw_json]) if params[:_raw_json].present?
    return nil if params[:name_value].blank?

    base = params[:_original].present? ? (safe_parse_json(params[:_original]) || {}) : {}

    result = base.merge(name: [build_contributor_name(params)])
    result[:type] = params[:type] if params[:type].present?
    apply_contributor_status(result, params)
    apply_contributor_role(result, base, params)
    result
  end
  # rubocop:enable Metrics/AbcSize

  def build_contributor_name(params)
    if params[:life_dates].present?
      { structuredValue: [{ value: params[:name_value], type: 'name' },
                          { value: params[:life_dates], type: 'life dates' }] }
    else
      { value: params[:name_value] }
    end
  end

  def apply_contributor_status(result, params)
    if params[:primary] == '1'
      result[:status] = 'primary'
    else
      result.delete(:status)
    end
  end

  # Update the first role's display value while preserving code/uri/source from _original.
  def apply_contributor_role(result, base, params)
    return if params[:role_value].blank?

    existing_role = base.dig(:role, 0) || {}
    result[:role] = [existing_role.merge(value: params[:role_value])]
  end

  def build_subject(params)
    return parse_raw_json(params[:_raw_json]) if params[:_raw_json].present?

    if params[:struct_parts].present?
      build_structured_subject(params)
    else
      build_simple_subject(params)
    end
  end

  def build_structured_subject(params)
    base = params[:_struct_original].present? ? (safe_parse_json(params[:_struct_original]) || {}) : {}
    parts = params[:struct_parts].filter_map { |p| compact_entry(p, required: :value) }
    return nil if parts.empty?

    base.merge(structuredValue: parts)
  end

  def build_simple_subject(params)
    return nil if params[:value].blank?

    build_value_with_source(params)
  end

  def build_form(params)
    return parse_raw_json(params[:_raw_json]) if params[:_raw_json].present?
    return nil if params[:value].blank?

    build_value_with_source(params)
  end

  # A subject or form: its value, type, and source code are edited; the rest of its source (e.g., a URI) is kept.
  def build_value_with_source(params)
    source = original(params).fetch(:source, {}).merge(code: params[:source_code]).compact_blank
    merge_onto_original(params, value: params[:value], type: params[:type], source: source.presence)
  end

  # rubocop:disable Metrics/AbcSize
  def build_event(params)
    return parse_raw_json(params[:_raw_json]) if params[:_raw_json].present?
    return nil if params[:date_value].blank? && params[:type].blank?

    base = params[:_original].present? ? (safe_parse_json(params[:_original]) || {}) : {}
    result = base.dup
    apply_event_type(result, params)
    apply_event_date(result, base, params)
    apply_event_location(result, base, params)
    apply_event_publisher(result, base, params)
    result
  end
  # rubocop:enable Metrics/AbcSize

  def apply_event_type(result, params)
    params[:type].present? ? result[:type] = params[:type] : result.delete(:type)
  end

  # rubocop:disable Metrics/AbcSize
  def apply_event_date(result, base, params)
    existing_date = base.dig(:date, 0) || {}

    if params[:date_start_value].present? || params[:date_end_value].present?
      structured = []
      structured << { value: params[:date_start_value], type: 'start' } if params[:date_start_value].present?
      structured << { value: params[:date_end_value], type: 'end' } if params[:date_end_value].present?
      result[:date] = [existing_date.merge(structuredValue: structured)]
    elsif params[:date_value].present?
      result[:date] = [existing_date.merge(value: params[:date_value])]
    end
  end
  # rubocop:enable Metrics/AbcSize

  def apply_event_location(result, base, params)
    return if params[:place_value].blank?

    # Preserve all original locations (e.g. value + MARC country code pair);
    # update only the first entry that has a value field.
    locs = base[:location]&.dup || []
    idx = locs.index { |l| l[:value].present? } || 0
    locs[idx] = (locs[idx] || {}).merge(value: params[:place_value])
    result[:location] = locs
  end

  def apply_event_publisher(result, base, params)
    if params[:publisher_value].present?
      existing_contributor = base.dig(:contributor, 0) || {}
      existing_name = existing_contributor.dig(:name, 0) || {}
      result[:contributor] = [existing_contributor.merge(
        type: existing_contributor[:type] || 'organization',
        name: [existing_name.merge(value: params[:publisher_value])],
        role: existing_contributor[:role].presence || [{ value: 'publisher' }]
      )]
    elsif base[:contributor].blank?
      result.delete(:contributor)
    end
  end

  # The first title and URL are edited; other titles and URLs, and the rest of the entry, are kept.
  def build_related_resource(params)
    return parse_raw_json(params[:_raw_json]) if params[:_raw_json].present?
    return nil if params[:title_value].blank? && params[:url].blank?

    base = original(params)
    merge_onto_original(params, type: params[:type], title: with_first_value(base[:title], params[:title_value]),
                                access: related_resource_access(base, params[:url]))
  end

  def related_resource_access(base, url)
    base.fetch(:access, {}).merge(url: with_first_value(base.dig(:access, :url), url)).compact_blank.presence
  end

  # @return [Array<Hash>, nil] the values with the first one's value replaced, or removed when blank
  def with_first_value(values, value)
    rest = Array(values).drop(1)
    first = (Array(values).first || {}).merge(value:)
    (value.present? ? [first, *rest] : rest).presence
  end

  def build_access(params)
    return nil if params.blank?

    existing_access = @existing.fetch(:access, {})
    physical_locations = entries(params[:physical_location])&.filter_map { |pl| build_access_value(pl) }
    access_contacts = entries(params[:access_contact])&.filter_map { |ac| build_access_value(ac) }

    existing_access.merge(
      physicalLocation: physical_locations.presence,
      accessContact: access_contacts.presence
    ).compact.presence
  end

  def build_access_value(params)
    return nil if params[:value].blank?

    merge_onto_original(params, value: params[:value], type: params[:type])
  end

  # The entry as rendered (its hidden _original), so that the fields the editor does not show are kept.
  # @return [Hash]
  def original(params)
    params[:_original].present? ? (safe_parse_json(params[:_original]) || {}) : {}
  end

  # Replaces the edited fields of the original entry. A blank edited field (e.g., a cleared type) is removed.
  def merge_onto_original(params, **edited)
    original(params).merge(edited).compact_blank
  end

  # @raise [InvalidJsonError] if the JSON is not valid or is not an object, rather than dropping the entry
  def parse_raw_json(str)
    parsed = JSON.parse(str)
    raise InvalidJsonError, "Not a JSON object: #{str}" unless parsed.is_a?(Hash)

    parsed.deep_symbolize_keys
  rescue JSON::ParserError => e
    raise InvalidJsonError, e.message
  end

  # For the hidden _original values that the editor renders, rather than JSON the user typed.
  def safe_parse_json(str)
    parsed = JSON.parse(str)
    parsed.respond_to?(:deep_symbolize_keys) ? parsed.deep_symbolize_keys : nil
  rescue JSON::ParserError
    nil
  end

  def compact_entry(hash, required:)
    return nil if hash[required].blank?

    hash.compact_blank
  end
end
