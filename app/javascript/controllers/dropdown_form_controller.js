import { Controller } from '@hotwired/stimulus'
import { Turbo } from '@hotwired/turbo-rails'
import { Dropdown } from 'bootstrap'

// A form in a Bootstrap dropdown menu, which Cancel closes without submitting.
// Cancel also resets the form, so the dropdown reopens with the values the page loaded with.
// While the dropdown is open, a page refresh (e.g., the object page's periodic morph) leaves it alone, so that it
// stays open and keeps what the user has typed. Submitting closes it, so that the page the submission returns to
// is rendered in full.
// When the submission is invalid, the response replaces a field with one showing its error (an invalid field
// target), so the dropdown reopens with focus on that field. Cancel then refreshes the page, since resetting the
// form would keep the error and the rejected value, which are the replaced field's defaults.
export default class extends Controller {
  static targets = ['toggle', 'form', 'invalidField']

  connect () {
    this.element.addEventListener('turbo:before-morph-element', this.preserveWhileOpen)
  }

  disconnect () {
    this.element.removeEventListener('turbo:before-morph-element', this.preserveWhileOpen)
  }

  cancel () {
    this.formTarget.reset()
    // Tom Select doesn't follow a form reset. Its selects in these forms start empty (e.g., the additional
    // recipients), so they are cleared.
    this.formTarget.querySelectorAll('select').forEach((select) => select.tomselect?.clear())
    const invalid = this.formTarget.querySelector('[aria-invalid="true"]')
    this.close()
    this.toggleTarget.focus()
    // Closed, the dropdown is morphed back to the field the page loaded with.
    if (invalid) Turbo.session.refresh(window.location.href)
  }

  invalidFieldTargetConnected (element) {
    // No longer a target, so that restoring the page from Turbo's cache (e.g., Back) doesn't reopen the dropdown.
    element.removeAttribute(`data-${this.identifier}-target`)
    Dropdown.getOrCreateInstance(this.toggleTarget).show()
    element.querySelector('[aria-invalid="true"]')?.focus()
  }

  close () {
    Dropdown.getOrCreateInstance(this.toggleTarget).hide()
  }

  preserveWhileOpen = (event) => {
    if (event.target === this.element && this.toggleTarget.getAttribute('aria-expanded') === 'true') {
      event.preventDefault()
    }
  }
}
