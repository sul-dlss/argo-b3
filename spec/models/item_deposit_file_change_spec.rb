# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ItemDepositFileChange do
  let(:item_deposit_action) { create(:item_deposit_action) }

  it 'rejects a change type other than added, deleted, or updated, even when inserted without validations' do
    expect do
      described_class.insert_all!([{ item_deposit_action_id: item_deposit_action.id, filepath: 'a.tif', # rubocop:disable Rails/SkipsModelValidations
                                     change_type: 'renamed' }])
    end.to raise_error(ActiveRecord::CheckViolation)
  end
end
