# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AggregateReportForm do
  let(:form) { described_class.new(source:, sections: %w[apo]) }
  let(:source) { 'all' }

  describe 'validation' do
    it 'is valid with a section' do
      expect(form).to be_valid
    end

    context 'without a section' do
      let(:form) { described_class.new(source:, sections: []) }

      it 'is invalid' do
        expect(form).not_to be_valid
        expect(form.errors[:sections]).to eq(['Select at least one section.'])
      end
    end

    context 'with an unknown section' do
      let(:form) { described_class.new(source:, sections: %w[unknown]) }

      it 'drops the section' do
        expect(form.sections).to eq([])
        expect(form).not_to be_valid
      end
    end
  end

  describe '#report_search_form' do
    subject(:search_form) { form.report_search_form(source_search_form:) }

    let(:source_search_form) { ResultsSearchForm.new(query: 'maps', page: 3, sort: 'title') }

    context 'with the last search as the source' do
      let(:source) { 'results' }

      it 'is the last search without its page and sort' do
        expect(search_form.attributes).to eq('query' => 'maps')
      end
    end

    context 'with all objects as the source' do
      it 'is a blank search' do
        expect(search_form.attributes).to eq({})
      end
    end
  end
end
