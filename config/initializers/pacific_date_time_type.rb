# frozen_string_literal: true

# A datetime that casts a date (a Date or a YYYY-MM-DD string) as midnight Pacific, e.g., an embargo release date.
class PacificDateTimeType < ActiveModel::Type::DateTime
  def type
    :pacific_datetime
  end

  private

  def cast_value(value)
    date = value if value.instance_of?(::Date)
    date ||= ::Date.iso8601(value) if value.is_a?(::String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/)
    return date.in_time_zone(Constants::TIME_ZONE) if date

    super
  rescue ::Date::Error
    nil
  end
end

ActiveModel::Type.register(:pacific_datetime, PacificDateTimeType)
