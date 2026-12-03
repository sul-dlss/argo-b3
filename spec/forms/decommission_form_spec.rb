# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DecommissionForm do
  subject(:form) { described_class.new(jira_ticket:) }

  context 'with an SDRO ticket' do
    let(:jira_ticket) { ' sdro-123 ' }

    it 'is valid and normalizes the ticket' do
      expect(form).to be_valid
      expect(form.jira_ticket).to eq('SDRO-123')
    end
  end

  context 'with a ticket number' do
    let(:jira_ticket) { '123' }

    it 'is valid and takes it as an SDRO ticket' do
      expect(form).to be_valid
      expect(form.jira_ticket).to eq('SDRO-123')
    end
  end

  context 'with another ticket' do
    let(:jira_ticket) { 'ABC-123' }

    it 'is invalid' do
      expect(form).not_to be_valid
      expect(form.errors[:jira_ticket]).to eq(['Must be "SDRO-" followed by a number, e.g., "SDRO-123"'])
    end
  end

  context 'without a ticket' do
    let(:jira_ticket) { ' ' }

    it 'is invalid' do
      expect(form).not_to be_valid
      expect(form.errors[:jira_ticket]).to eq(["can't be blank"])
    end
  end
end
