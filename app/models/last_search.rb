# frozen_string_literal: true

# A user's most recent item search, kept in the database since a large search overflows a cookie.
class LastSearch < ApplicationRecord
  belongs_to :user

  # Replaces the user's last search, clearing any recorded search position.
  # Upserting keeps concurrent searches (e.g., from two tabs) from colliding on the unique user_id.
  def self.record(user:, search_form:, total_results:)
    attributes = { user_id: user.id, search_form_attributes: search_form.attributes, total_results:,
                   search_position: nil, search_position_druid: nil }
    upsert(attributes, unique_by: :user_id) # rubocop:disable Rails/SkipsModelValidations
  end

  # Slicing drops attributes stored by older versions of the form.
  def to_search_form
    ResultsSearchForm.new(search_form_attributes.slice(*ResultsSearchForm.attribute_names))
  end

  # @return [Integer, nil] the position recorded for druid, or nil if it was recorded for another druid
  def position_for(druid)
    search_position if search_position_druid == druid
  end

  def remember_position(druid:, position:)
    update!(search_position: position, search_position_druid: druid)
  end
end
