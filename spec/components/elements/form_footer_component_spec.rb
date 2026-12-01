# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Elements::FormFooterComponent, type: :component do
  let(:cancel_confirm) { I18n.t('edit.cancel_confirm') }

  context 'with a cancel path' do
    it 'renders Cancel before the actions' do
      render_inline(described_class.new(cancel_path: '/objects/druid:bc123df4567')) do
        '<button type="submit">Save</button>'.html_safe
      end

      expect(page).to have_css('div.d-flex > a.btn-link:first-child[href="/objects/druid:bc123df4567"]', text: 'Cancel')
      expect(page).to have_css('div.d-flex > a + button', text: 'Save')
      expect(page).to have_no_css('a[data-turbo-confirm]')
    end
  end

  context 'with a cancel path that confirms' do
    it 'renders Cancel asking for confirmation' do
      render_inline(described_class.new(cancel_path: '/objects/druid:bc123df4567', confirm_cancel: true))

      expect(page).to have_css("a[data-turbo-confirm='#{cancel_confirm}']", text: 'Cancel')
    end
  end

  context 'without a cancel path' do
    it 'renders only the actions' do
      render_inline(described_class.new) { '<button type="submit">Impersonate</button>'.html_safe }

      expect(page).to have_no_link('Cancel')
      expect(page).to have_button('Impersonate')
    end
  end

  context 'when sticky' do
    it 'renders Cancel and the actions in a sticky footer' do
      render_inline(described_class.new(cancel_path: '/objects/druid:bc123df4567', sticky: true)) do
        '<button type="submit">Save</button>'.html_safe
      end

      expect(page).to have_css('section.sticky-bottom.mt-5 > div > a.btn-link:first-child', text: 'Cancel')
      expect(page).to have_css('section.sticky-bottom > div > a + button', text: 'Save')
    end
  end

  context 'when not sticky' do
    it 'does not render a sticky footer' do
      render_inline(described_class.new) { '<button type="submit">Save</button>'.html_safe }

      expect(page).to have_no_css('.sticky-bottom')
    end
  end
end
