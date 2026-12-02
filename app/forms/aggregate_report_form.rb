# frozen_string_literal: true

# Form object for choosing the source and sections of an aggregate report.
class AggregateReportForm < ApplicationForm
  # More druids than this make the report's searches slow.
  MAX_DRUIDS = 10_000

  # results (the last search), druids (the druid list), or all (all objects the user can read)
  attribute :source, :string, default: 'druids'

  attribute :druid_list, :string
  validates :druid_list, presence: { message: 'Enter at least one druid.' }, if: :druids_source?
  validate :druid_list_length, if: :druids_source?

  attribute :sections, array: true, default: -> { [] }
  normalizes :sections, with: ->(sections) { sections & AggregateReports::Sections::KEYS }
  validates :sections, presence: { message: 'Select at least one section.' }

  def druids_source?
    source == 'druids'
  end

  # @return [Array<String>] the prefixed druids of the druid list
  def druids
    DruidSupport.parse_list(druid_list)
  end

  # The search whose objects the report covers. A druid list is stored, so that the report's links can search for it.
  # @param last_search_form [ResultsSearchForm, nil]
  # @return [ResultsSearchForm]
  def report_search_form(last_search_form:)
    case source
    when 'results'
      (last_search_form || ResultsSearchForm.new).without(page: nil, sort: nil)
    when 'druids'
      ResultsSearchForm.new(druid_list_ids: [DruidList.for(druids:).id.to_s])
    else
      ResultsSearchForm.new
    end
  end

  private

  def druid_list_length
    druid_count = druids.uniq.size
    return if druid_count <= MAX_DRUIDS

    errors.add(:druid_list, "The list has #{ActiveSupport::NumberHelper.number_to_delimited(druid_count)} druids. " \
                            "Shorten it to #{ActiveSupport::NumberHelper.number_to_delimited(MAX_DRUIDS)} " \
                            'druids or fewer.')
  end
end
