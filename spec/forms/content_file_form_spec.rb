# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ContentFileForm do
  describe '.from_model' do
    subject(:form) { described_class.from_model(content_file) }

    {
      { publish: true, preserve: true } => 'publish_and_preserve',
      { publish: true, preserve: false } => 'publish_only',
      { publish: false, preserve: true } => 'preserve_only'
    }.each do |attributes, administrative|
      context "when publish is #{attributes[:publish]} and preserve is #{attributes[:preserve]}" do
        let(:content_file) { build(:content_file, **attributes) }

        it "maps to #{administrative}" do
          expect(form.administrative).to eq(administrative)
        end
      end
    end
  end

  describe 'language tag validation' do
    subject(:form) { described_class.from_model(content_file).tap { it.mime_type = 'image/tiff' } }

    let(:content_file) { build(:content_file, language_tag:) }

    context 'when the language tag is RFC 4646' do
      let(:language_tag) { 'fr-CA' }

      it { is_expected.to be_valid }
    end

    context 'when the language tag is not RFC 4646' do
      let(:language_tag) { 'es_MX' }

      it 'has an error on the language tag' do
        expect(form).not_to be_valid
        expect(form.errors[:language_tag]).to include('is not a valid RFC 4646 language tag (e.g., en or en-US)')
      end
    end
  end
end
