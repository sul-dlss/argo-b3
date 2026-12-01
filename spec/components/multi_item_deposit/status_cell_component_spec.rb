# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MultiItemDeposit::StatusCellComponent, type: :component do
  context 'when there are no errors or warnings' do
    it 'renders OK' do
      render_inline(described_class.new(errors: [], warnings: []))

      expect(page).to have_text('OK')
      expect(page).to have_no_css('span')
    end
  end

  context 'when there are errors and warnings' do
    it 'lists the errors with an icon and screen reader prefix, then the warnings' do
      render_inline(described_class.new(errors: ['Not an Item'], warnings: ['Empty files: a.txt']))

      expect(page.all('li').map { |item| item.text.squish }).to eq(['Error: Not an Item', 'Empty files: a.txt'])
      expect(page).to have_css('li > span.text-danger i.bi-exclamation-triangle-fill[aria-hidden="true"]')
      expect(page).to have_css('li > span.text-danger span.visually-hidden', text: 'Error:')
      expect(page).to have_css('li > span:not(.text-danger)', text: 'Empty files: a.txt')
    end
  end
end
