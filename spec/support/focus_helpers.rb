# frozen_string_literal: true

# Helpers for asserting that a page opens at an element (see focus_on_load_controller.js).
module FocusHelpers
  # @return [Boolean] true if the page is scrolled so that the first element matching selector is at the top of the
  #   window, below its scroll margin, or as near it as the page allows (i.e., scrolled to the bottom)
  def scrolled_to?(selector)
    page.evaluate_script(<<~JS)
      document.querySelector(#{selector.to_json}).getBoundingClientRect().top <= 20 ||
        window.scrollY + window.innerHeight >= document.documentElement.scrollHeight - 1
    JS
  end

  # Presses Tab and returns whether focus moved to an element after the first one matching selector.
  def tab_moves_past?(selector)
    page.send_keys(:tab)
    page.evaluate_script(<<~JS)
      (() => {
        const element = document.querySelector(#{selector.to_json})
        const active = document.activeElement
        return active !== document.body && !element.contains(active) &&
          Boolean(element.compareDocumentPosition(active) & Node.DOCUMENT_POSITION_FOLLOWING)
      })()
    JS
  end

  RSpec.configure do |config|
    config.include self, type: :system
  end
end
