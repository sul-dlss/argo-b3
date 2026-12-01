# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Search::Facets do
  describe '#find_config_by_form_field' do
    it 'returns the correct facet config for a given form field' do
      expect(described_class.find_config_by_form_field(:object_types)).to eq(Search::Facets::OBJECT_TYPES)
    end

    it 'returns nil for an unknown form field' do
      expect(described_class.find_config_by_form_field(:unknown_field)).to be_nil
    end
  end

  describe '#find_config_by_exclude_form_field' do
    it 'returns the facet config that excludes values with the form field' do
      expect(described_class.find_config_by_exclude_form_field(:collection_druids_exclude))
        .to eq(Search::Facets::COLLECTIONS)
    end

    it 'returns nil for a form field that is not an exclude form field' do
      expect(described_class.find_config_by_exclude_form_field(:collection_druids)).to be_nil
    end
  end

  describe 'ALL' do
    it 'has a search form attribute for each exclude and operator form field' do
      form_fields = described_class::ALL.flat_map { |config| [config.exclude_form_field, config.operator_form_field] }
      expect(SearchForm.attribute_names).to include(*form_fields.compact.map(&:to_s))
    end

    it 'offers an And/Or toggle only on checkbox facets' do
      expect(described_class::ALL.select(&:operator_form_field)).to all(have_attributes(checkbox: true))
    end
  end

  describe 'SIDEBAR' do
    it 'includes every facet that declares how it loads' do
      expect(described_class::SIDEBAR).to match_array(described_class::ALL.select(&:loading))
    end

    it 'gives each lazy facet an index endpoint to load from' do
      expect(described_class::SIDEBAR.select(&:lazy?))
        .to all(have_attributes(facet_resource: be_present, facet_index: true))
    end
  end

  describe '#missing_value?' do
    it 'returns true for the missing value' do
      expect(described_class.missing_value?('_missing_value')).to be true
    end

    it 'returns false for other values' do
      expect(described_class.missing_value?('English')).to be false
    end
  end
end
