# frozen_string_literal: true

# Form object for creating/updating an APO (Admin Policy Object)
# Note that this is a subclass of CocinaModels::AdminPolicy, not ApplicationForm. See README for explanation.
class ApoForm < CocinaModels::AdminPolicy
  include Voids::PermittedParams
  include TitleFormConcern

  # All APOs registered here are governed by the ur APO.
  attribute :apo_druid, :string, default: -> { Settings.ur_apo_druid }

  # description_hash and tags are derived from other fields rather than submitted.
  def self.immutable_attributes
    %i[apo_druid description_hash tags]
  end

  validates :title, presence: true
  before_validation :populate_description_hash_from_title, if: -> { title.present? }
end
