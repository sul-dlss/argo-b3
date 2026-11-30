# frozen_string_literal: true

# Validates that an attribute is an RFC 4646 language tag (e.g., en or en-US), using the same check as cocina-models'
# LanguageTagVisitorValidator, so a tag that passes here is accepted by cocina. The check is syntactic only.
# Blank values are skipped.
class LanguageTagValidator < ActiveModel::EachValidator
  def self.valid?(language_tag)
    I18n::Locale::Tag::Rfc4646.tag(language_tag).present?
  end

  def validate_each(record, attribute, value)
    return if value.blank? || self.class.valid?(value)

    record.errors.add(attribute, I18n.t('errors.language_tag.invalid'))
  end
end
