# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Help' do
  # Not signed in: help pages are public.
  before { stub_const('HelpPage::DIRECTORY', Rails.root.join('spec/fixtures/help')) }

  describe 'index' do
    it 'renders the index with the pages by section, in section order' do
      get '/help'

      expect(response).to have_http_status(:ok)
      page = Capybara.string(response.body)
      expect(page).to have_css('h1', text: 'Test help')
      expect(page).to have_link('Getting around', href: '/help/getting-around')
      expect(page).to have_css('h2', text: 'Getting started')
      expect(page.all('h2').map(&:text)).to eq(['Getting started', 'Register'])
      expect(page).to have_text('Register an item: Register one item.')
    end

    it 'renders the index as Markdown' do
      get '/help.md'

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('text/markdown')
      expect(response.body).to start_with("# Test help\n\nHelp for testing.")
      expect(response.body).to include("## Register\n\n" \
                                       '- [Register an item](http://www.example.com/help/register-an-item.md): ' \
                                       'Register one item.')
    end
  end

  describe 'show' do
    it 'renders the page, linking to other pages as HTML' do
      get '/help/getting-around'

      expect(response).to have_http_status(:ok)
      page = Capybara.string(response.body)
      expect(page).to have_css('h1', text: 'Getting around')
      expect(page).to have_link('Argo B3 help', href: '/help')
      expect(page).to have_link('Register an item', href: 'register-an-item#notes')
      expect(page).to have_css('code', text: 'Search')
    end

    it 'renders the page as Markdown' do
      get '/help/getting-around.md'

      expect(response.media_type).to eq('text/markdown')
      expect(response.body).to eq("# Getting around\n\nWhere things are.\n\n" \
                                  "Click `Search`. See [Register an item](register-an-item.md#notes).\n")
    end

    it 'returns not found for an unknown page' do
      get '/help/no-such-page'

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'llms.txt' do
    it 'lists the Markdown pages by section' do
      get '/llms.txt'

      expect(response.media_type).to eq('text/plain')
      expect(response.body).to start_with("# Argo B3 help\n\n> Help for testing.")
      expect(response.body).to include("## Getting started\n\n" \
                                       '- [Getting around](http://www.example.com/help/getting-around.md): ' \
                                       'Where things are.')
    end
  end
end
