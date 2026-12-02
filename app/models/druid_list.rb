# frozen_string_literal: true

# A stored list of druids that a search can be limited to (SearchForm#druid_list_ids), so that links to the
# search carry the list's id rather than up to thousands of druids.
# Lists are kept, since links to them (and pins of searches using them) may be shared.
class DruidList < ApplicationRecord
  # @param druids [Array<String>] druids, with or without the druid: prefix
  # @return [DruidList] the stored list of the druids, created if no list has the same druids
  def self.for(druids:)
    normalized_druids = druids.map { |druid| DruidSupport.prefixed_druid_from(druid) }.uniq.sort
    create_or_find_by!(digest: Digest::SHA256.hexdigest(normalized_druids.join(','))) do |druid_list|
      druid_list.druids = normalized_druids
    end
  end

  def name
    "Druid list of #{ActiveSupport::NumberHelper.number_to_delimited(druids.size)} " \
      "#{'druid'.pluralize(druids.size)}"
  end
end
