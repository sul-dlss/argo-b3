# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Edit::DepositRecipientsComponent, type: :component do
  let(:component) { described_class.new(form:, options:) }
  let(:form) { ActionView::Helpers::FormBuilder.new(:deposit, deposit_form, vc_test_view_context, {}) }
  let(:deposit_form) { DepositDraftForm.new(recipient_ids: %w[7]) }
  let(:options) { [['Jane Stanford (jlstan)', 7]] }

  it 'renders a searchable select of users with the chosen recipients and help text' do
    render_inline(component)

    expect(page).to have_select('Additional recipients', multiple: true, visible: :all,
                                                         selected: ['Jane Stanford (jlstan)'])
    expect(page).to have_css('select[name="deposit[recipient_ids][]"][data-controller="tom-select"]' \
                             '[data-tom-select-url-value="/user_options"][data-tom-select-load-blank-value="false"]',
                             visible: :all)
    expect(page).to have_text('Other Argo users to notify when this deposit completes or fails.')
  end

  context 'with help text' do
    let(:component) { described_class.new(form:, options:, help_text: 'Notified when it settles.') }

    it 'renders it in place of the default' do
      render_inline(component)

      expect(page).to have_text('Notified when it settles.')
      expect(page).to have_no_text('Other Argo users to notify when this deposit completes or fails.')
    end
  end
end
