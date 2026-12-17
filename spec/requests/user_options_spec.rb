# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'User options' do
  let(:user) { create(:user, name: 'Jane Stanford', email_address: 'jlstan@stanford.edu') }

  before do
    create(:user, name: 'Leland Stanford', email_address: 'lstanford@stanford.edu')
    create(:user, name: 'David Starr Jordan', email_address: 'dsj@stanford.edu')
    sign_in(user)
  end

  it 'returns the other users matching the name or SUNet ID as JSON options' do
    get '/user_options', params: { q: ' stan ' }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq([{ 'value' => User.find_by!(name: 'Leland Stanford').id,
                                          'text' => 'Leland Stanford (lstanford)' }])
  end

  it 'returns no options for a blank query' do
    get '/user_options', params: { q: '' }

    expect(response.parsed_body).to eq([])
  end
end
