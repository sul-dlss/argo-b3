# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PacificDateTimeType do
  subject(:type) { described_class.new }

  it 'casts a date string as midnight Pacific standard time' do
    expect(type.cast('2027-01-01')).to eq(Time.zone.parse('2027-01-01T08:00:00Z'))
  end

  it 'casts a date string as midnight Pacific daylight time' do
    expect(type.cast('2027-06-01')).to eq(Time.zone.parse('2027-06-01T07:00:00Z'))
  end

  it 'casts a Date as midnight Pacific' do
    expect(type.cast(Date.new(2027, 1, 1))).to eq(Time.zone.parse('2027-01-01T08:00:00Z'))
  end

  it 'keeps the time of a datetime string' do
    expect(type.cast('2027-01-01T00:00:00Z')).to eq(Time.zone.parse('2027-01-01T00:00:00Z'))
  end

  it 'keeps the time of a DateTime' do
    expect(type.cast(DateTime.parse('2027-01-01T00:00:00Z'))).to eq(Time.zone.parse('2027-01-01T00:00:00Z'))
  end

  it 'casts an invalid date string to nil' do
    expect(type.cast('2027-02-30')).to be_nil
  end

  it 'casts a blank string to nil' do
    expect(type.cast('')).to be_nil
  end
end
