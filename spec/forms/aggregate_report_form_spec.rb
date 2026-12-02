# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AggregateReportForm do
  let(:form) { described_class.new(source:, druid_list:, sections: %w[apo]) }
  let(:source) { 'druids' }
  let(:druid_list) { 'bc123df4567' }

  # Druids that vary at their start and end, separated by newlines.
  def druid_list_of(count)
    Array.new(count) { |index| format('bc%<num1>03ddf%<num2>04d', num1: index % 1000, num2: index) }.join("\n")
  end

  describe 'validation' do
    it 'is valid with a druid list and a section' do
      expect(form).to be_valid
    end

    context 'without a section' do
      let(:form) { described_class.new(source:, druid_list:, sections: []) }

      it 'is invalid' do
        expect(form).not_to be_valid
        expect(form.errors[:sections]).to eq(['Select at least one section.'])
      end
    end

    context 'with an unknown section' do
      let(:form) { described_class.new(source:, druid_list:, sections: %w[unknown]) }

      it 'drops the section' do
        expect(form.sections).to eq([])
        expect(form).not_to be_valid
      end
    end

    context 'with a blank druid list' do
      let(:druid_list) { " \n" }

      it 'is invalid' do
        expect(form).not_to be_valid
        expect(form.errors[:druid_list]).to eq(['Enter at least one druid.'])
      end
    end

    context 'with 10,000 druids' do
      let(:druid_list) { druid_list_of(10_000) }

      it 'is valid' do
        expect(form).to be_valid
      end
    end

    context 'with more than 10,000 druids' do
      let(:druid_list) { druid_list_of(10_001) }

      it 'is invalid' do
        expect(form).not_to be_valid
        expect(form.errors[:druid_list])
          .to eq(['The list has 10,001 druids. Shorten it to 10,000 druids or fewer.'])
      end
    end

    context 'with all objects as the source' do
      let(:source) { 'all' }
      let(:druid_list) { nil }

      it 'does not require a druid list' do
        expect(form).to be_valid
      end
    end
  end

  describe '#report_search_form' do
    subject(:search_form) { form.report_search_form(last_search_form:) }

    let(:last_search_form) { ResultsSearchForm.new(query: 'maps', page: 3, sort: 'title') }

    context 'with the last search as the source' do
      let(:source) { 'results' }

      it 'is the last search without its page and sort' do
        expect(search_form.attributes).to eq('query' => 'maps')
      end
    end

    context 'with a druid list as the source' do
      let(:druid_list) { "bc123df4567\ncd234fg5678" }

      it 'is a search of the stored druid list' do
        # Building the search stores the list.
        attributes = search_form.attributes

        stored_list = DruidList.sole
        expect(stored_list.druids).to eq(%w[druid:bc123df4567 druid:cd234fg5678])
        expect(attributes).to eq('druid_list_ids' => [stored_list.id.to_s])
      end
    end

    context 'with all objects as the source' do
      let(:source) { 'all' }

      it 'is a blank search' do
        expect(search_form.attributes).to eq({})
      end
    end
  end
end
