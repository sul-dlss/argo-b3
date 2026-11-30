# frozen_string_literal: true

require 'rails_helper'

RSpec.describe LanguageTagValidator do
  let(:validatable_class) do
    Class.new do
      include ActiveModel::Validations

      attr_accessor :language_tag

      validates :language_tag, language_tag: true

      def self.name
        'ValidatableForLanguageTag'
      end
    end
  end
  let(:record) { validatable_class.new }

  %w[en en-US zh-Hant fr-CA].each do |language_tag|
    it "is valid for #{language_tag}" do
      record.language_tag = language_tag
      expect(record).to be_valid
    end
  end

  it 'is valid when blank' do
    record.language_tag = nil
    expect(record).to be_valid
  end

  %w[es_MX en--US 123].each do |language_tag|
    it "is invalid for #{language_tag}" do
      record.language_tag = language_tag
      expect(record).not_to be_valid
      expect(record.errors[:language_tag]).to include('is not a valid RFC 4646 language tag (e.g., en or en-US)')
    end
  end
end
