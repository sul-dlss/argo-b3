# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User do
  describe '#sunetid' do
    subject(:user) { described_class.new(email_address: 'a.user@stanford.edu') }

    it 'returns the SUNetID by removing the email suffix' do
      expect(user.sunetid).to eq('a.user')
    end
  end

  describe '.search' do
    let!(:jane) { create(:user, name: 'Jane Stanford', email_address: 'jlstan@stanford.edu') }
    let!(:leland) { create(:user, name: 'Leland Stanford', email_address: 'lstanford@stanford.edu') }

    before { create(:user, name: 'David Starr Jordan', email_address: 'dsj@stanford.edu') }

    it 'finds users by the start of their name or any word in it, by name' do
      expect(described_class.search('stan')).to eq([jane, leland])
      expect(described_class.search('LEL')).to eq([leland])
    end

    it 'finds users by the start of their SUNet ID' do
      expect(described_class.search('jlst')).to eq([jane])
    end

    it 'matches wildcard characters literally' do
      expect(described_class.search('%')).to be_empty
    end
  end

  describe '#label' do
    it 'returns the name and SUNet ID' do
      expect(described_class.new(name: 'Jane Stanford', email_address: 'jlstan@stanford.edu').label)
        .to eq('Jane Stanford (jlstan)')
    end
  end
end
