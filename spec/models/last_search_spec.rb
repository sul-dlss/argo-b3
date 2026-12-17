# frozen_string_literal: true

require 'rails_helper'

RSpec.describe LastSearch do
  let(:user) { create(:user) }

  describe '.record' do
    context 'when the user has a last search with a search position' do
      before do
        create(:last_search, user:, search_position: 3, search_position_druid: 'druid:bc123df4567')
      end

      it 'replaces it and clears the search position' do
        described_class.record(user:, search_form: ResultsSearchForm.new(query: 'cats'), total_results: 42)

        expect(described_class.where(user:).sole)
          .to have_attributes(total_results: 42, search_position: nil, search_position_druid: nil)
        expect(user.reload.last_search.to_search_form.query).to eq('cats')
      end
    end
  end

  describe '#position_for' do
    let(:last_search) { create(:last_search, search_position: 3, search_position_druid: 'druid:bc123df4567') }

    it 'returns the position recorded for the druid' do
      expect(last_search.position_for('druid:bc123df4567')).to eq(3)
    end

    it 'returns nil for another druid' do
      expect(last_search.position_for('druid:zz999zz9999')).to be_nil
    end
  end
end
