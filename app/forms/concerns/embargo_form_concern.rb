# frozen_string_literal: true

# Concern for the with_embargo toggle used by forms that support setting an embargo.
module EmbargoFormConcern
  extend ActiveSupport::Concern

  included do
    attribute :with_embargo, :boolean
    validates :embargo_release_date, presence: true, if: -> { with_embargo && !embargo_release_date_typed? }
    validate :embargo_release_date_typed_as_date, if: -> { with_embargo && embargo_release_date_typed? }

    before_validation :nullify_embargo_access_rights, if: -> { with_embargo == false }
  end

  # Remembers the value as typed, since the attribute's type loosely parses (e.g., 2026/03/01) or drops
  # (e.g., 2026-02-30) a value that is not a YYYY-MM-DD date.
  def embargo_release_date=(value)
    value = value.strip if value.is_a?(String)
    @embargo_release_date_typed = value.is_a?(String) ? value : nil
    super
  end

  # @return [String, nil] the embargo release date as typed, when it was typed (not, e.g., read from the object)
  attr_reader :embargo_release_date_typed

  # The embargo release date as it would be typed, so that assigning it again (e.g., when the form is serialized for
  # a job) validates and casts as the typed value did.
  # @return [String, nil]
  def embargo_release_date_as_typed
    embargo_release_date_typed.presence || embargo_release_date_iso8601
  end

  # The UTC date is the date entered, whether it was saved as midnight Pacific or (by older tools) midnight UTC.
  # @return [String, nil] the embargo release date as YYYY-MM-DD
  def embargo_release_date_iso8601
    embargo_release_date.utc.to_date.iso8601 if embargo_release_date
  end

  private

  def embargo_release_date_typed?
    embargo_release_date_typed.present?
  end

  def embargo_release_date_typed_as_date
    return if embargo_release_date_typed.match?(/\A\d{4}-\d{2}-\d{2}\z/) &&
              Date.valid_date?(*embargo_release_date_typed.split('-').map(&:to_i))

    errors.add(:embargo_release_date, I18n.t('edit.items.fields.embargo_release_date.validations.format'))
  end

  # Call this from the form initializer to set the with_embargo toggle.
  # When with_embargo is not provided, e.g., when not initialized from form params,
  # it is derived from the embargo release date.
  def derive_with_embargo
    self.with_embargo = embargo_release_date.present? if with_embargo.nil?
  end

  # When built from a cocina object, with_embargo is derived from its embargo release date.
  def model_attrs_for(cocina_object)
    super.then { |attrs| attrs.merge(with_embargo: attrs[:embargo_release_date].present?) }
  end

  def nullify_embargo_access_rights
    self.embargo_release_date = nil
    self.embargo_view = nil
    self.embargo_download = nil
    self.embargo_location = nil
  end
end
