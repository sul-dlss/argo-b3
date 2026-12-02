# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DruidList do
  describe '.for' do
    it 'stores the druids prefixed, de-duplicated, and sorted' do
      druid_list = described_class.for(druids: %w[cd234fg5678 druid:bc123df4567 bc123df4567])

      expect(druid_list.reload.druids).to eq(%w[druid:bc123df4567 druid:cd234fg5678])
    end

    it 'returns the stored list for the same druids, in any order or form' do
      druid_list = described_class.for(druids: %w[druid:bc123df4567 druid:cd234fg5678])

      expect(described_class.for(druids: %w[cd234fg5678 bc123df4567])).to eq(druid_list)
      expect(described_class.count).to eq(1)
    end

    it 'stores a new list for different druids' do
      druid_list = described_class.for(druids: %w[druid:bc123df4567])

      expect(described_class.for(druids: %w[druid:df345gh6789])).not_to eq(druid_list)
    end
  end

  describe '#name' do
    it 'names the list by its number of druids' do
      expect(build(:druid_list, druids: %w[druid:bc123df4567]).name).to eq('Druid list of 1 druid')
      expect(build(:druid_list).name).to eq('Druid list of 2 druids')
    end
  end
end
