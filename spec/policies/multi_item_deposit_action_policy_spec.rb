# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDepositActionPolicy, type: :policy do
  subject(:policy) { described_class.new(multi_item_deposit_action, user:) }

  let(:multi_item_deposit_action) { create(:multi_item_deposit_action, user: owner) }
  let(:owner) { create(:user) }

  describe 'relation scope' do
    subject(:scope) do
      described_class.new(user:).apply_scope(MultiItemDepositAction.all, type: :active_record_relation)
    end

    let!(:user_multi_item_deposit_action) { create(:multi_item_deposit_action, user:) }
    let!(:other_user_multi_item_deposit_action) { create(:multi_item_deposit_action) }

    context 'when an admin' do
      let(:user) { create(:user, :admin) }

      it 'returns the Multi-Item Deposits of all users' do
        expect(scope).to contain_exactly(user_multi_item_deposit_action, other_user_multi_item_deposit_action)
      end
    end

    context 'when not an admin' do
      let(:user) { create(:user) }

      it 'returns only the Multi-Item Deposits of the user' do
        expect(scope).to contain_exactly(user_multi_item_deposit_action)
      end
    end
  end

  describe '#edit?' do
    subject { policy.apply(:edit?) }

    context 'when the multi-item deposit action belongs to the user' do
      let(:user) { owner }

      it { is_expected.to be true }
    end

    context 'when the multi-item deposit action belongs to another user' do
      let(:user) { create(:user) }

      it { is_expected.to be false }
    end
  end

  describe '#show?' do
    subject { policy.apply(:show?) }

    context 'when the multi-item deposit action belongs to the user' do
      let(:user) { owner }

      it { is_expected.to be true }
    end

    context 'when the user is an additional recipient' do
      let(:multi_item_deposit_action) { create(:multi_item_deposit_action, user: owner, step: 'submitted') }
      let(:user) { create(:user) }

      before { multi_item_deposit_action.recipients << user }

      it { is_expected.to be true }

      it 'does not let the recipient edit or delete it' do
        expect(policy.apply(:edit?)).to be false
        expect(policy.apply(:update?)).to be false
        expect(policy.apply(:destroy?)).to be false
      end
    end

    context 'when the user is an additional recipient of a Multi-Item Deposit not yet submitted' do
      let(:multi_item_deposit_action) { create(:multi_item_deposit_action, user: owner, step: 'deposit') }
      let(:user) { create(:user) }

      # E.g., Deposit Initiation found errors after the recipients were chosen.
      before { multi_item_deposit_action.recipients << user }

      it { is_expected.to be false }
    end

    context 'when the multi-item deposit action belongs to another user' do
      let(:user) { create(:user) }

      it { is_expected.to be false }
    end
  end

  describe '#destroy?' do
    subject { policy.apply(:destroy?) }

    context 'when the multi-item deposit action belongs to the user' do
      let(:user) { owner }

      it { is_expected.to be true }
    end

    context 'when the multi-item deposit action belongs to another user' do
      let(:user) { create(:user) }

      it { is_expected.to be false }
    end
  end
end
