# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Decommission an item' do
  let(:druid) { 'druid:bc123df4567' }
  let(:user) { create(:user, :admin) }

  before do
    allow(Sdr::DecommissionService).to receive(:call).and_return(3)
    sign_in(user)
  end

  describe 'POST /objects/:druid/decommission' do
    it 'decommissions the item with the normalized ticket and redirects with a toast' do
      post object_decommission_path(druid), params: { decommission: { jira_ticket: ' 123 ' } }

      expect(response).to redirect_to(object_path(druid))
      expect(response).to have_http_status(:see_other)
      expect(flash[:toast]).to eq('Item decommissioned. Accessioning started.')
      expect(Sdr::DecommissionService).to have_received(:call)
        .with(druid:, jira_ticket: 'SDRO-123', user_name: user.sunetid)
    end

    it 'tracks the Deposit of the version that decommissioned the item' do
      post object_decommission_path(druid), params: { decommission: { jira_ticket: 'SDRO-123' } }

      expect(TrackedDeposit.sole).to have_attributes(druid:, version: 3, user:)
      expect(TrackedDeposit.sole.recipients).to be_empty
    end

    context 'when the item was already decommissioned' do
      before do
        allow(Sdr::DecommissionService).to receive(:call).and_return(nil)
      end

      it 'redirects with a toast' do
        post object_decommission_path(druid), params: { decommission: { jira_ticket: 'SDRO-123' } }

        expect(flash[:toast]).to eq('This item has already been decommissioned.')
        expect(TrackedDeposit.count).to eq(0)
      end
    end

    context 'with an invalid ticket' do
      it 'does not decommission the item and replaces the field with one showing the error' do
        post object_decommission_path(druid), params: { decommission: { jira_ticket: 'ABC-1' } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.media_type).to eq('text/vnd.turbo-stream.html')
        expect(flash).to be_empty
        expect(response.body).to include('<turbo-stream action="replace" target="decommission-jira-ticket">')
        # The HTML5 parser keeps a template's content out of the document, so it is parsed on its own.
        field = Capybara.string(response.body[%r{<template>(.*)</template>}m, 1])
        expect(field).to have_invalid_feedback('JIRA ticket',
                                               'Must be "SDRO-" followed by a number, e.g., "SDRO-123"')
        expect(field).to have_field('JIRA ticket', with: 'ABC-1')
        expect(field).to have_css('.invalid-feedback[role="alert"]')
        expect(Sdr::DecommissionService).not_to have_received(:call)
      end
    end

    context 'when the item cannot be decommissioned' do
      before do
        allow(Sdr::DecommissionService).to receive(:call)
          .and_raise(Sdr::DecommissionService::CannotDecommissionError, 'This item has a draft.')
      end

      it 'redirects with a warning' do
        post object_decommission_path(druid), params: { decommission: { jira_ticket: 'SDRO-123' } }

        expect(response).to redirect_to(object_path(druid))
        expect(flash[:warning]).to eq('This item has a draft.')
      end
    end

    context 'when decommissioning fails' do
      before do
        allow(Sdr::DecommissionService).to receive(:call).and_raise(Sdr::Repository::Error, 'Oops')
        allow(Honeybadger).to receive(:notify)
      end

      it 'redirects with an error and notifies' do
        post object_decommission_path(druid), params: { decommission: { jira_ticket: 'SDRO-123' } }

        expect(flash[:danger]).to eq('Decommissioning failed. Try again, or contact SDR support if the problem ' \
                                     'continues.')
        expect(Honeybadger).to have_received(:notify)
      end
    end

    context 'when the user is not an admin' do
      let(:user) { create(:user, :reader) }

      it 'does not decommission the item' do
        post object_decommission_path(druid), params: { decommission: { jira_ticket: 'SDRO-123' } }

        expect(Sdr::DecommissionService).not_to have_received(:call)
        expect(flash[:danger]).to eq('You are not authorized to perform the requested action.')
      end
    end
  end
end
