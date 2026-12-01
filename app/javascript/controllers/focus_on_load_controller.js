import { Controller } from '@hotwired/stimulus'

// Scrolls to and focuses an element whenever it is rendered (e.g., the results of a check), so that the page opens at
// it and a screen reader reads it.
// An element that is not otherwise focusable (e.g., a heading or an alert) is given tabindex="-1", so that it can be
// focused and the next Tab moves on to what follows it.
export default class extends Controller {
  connect () {
    // Deferred so that Turbo's own scrolling after rendering (e.g., to the top of the page) happens first.
    this.frame = window.requestAnimationFrame(() => this.focus())
  }

  disconnect () {
    window.cancelAnimationFrame(this.frame)
  }

  focus () {
    if (!this.element.matches('a[href], button, input, select, textarea, [tabindex]')) {
      this.element.setAttribute('tabindex', '-1')
    }

    this.element.focus({ preventScroll: true })
    this.element.scrollIntoView({ block: 'start' })
  }
}
