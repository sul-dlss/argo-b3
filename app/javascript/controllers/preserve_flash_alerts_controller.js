import { Controller } from '@hotwired/stimulus'

// Keeps the alerts in #flash-alerts when Turbo morphs the page and the new page has no alerts of its own
// (e.g., when a page refreshes itself, and the refreshed page no longer carries the flash). The existing
// nodes are left in place rather than re-inserted, so screen readers don't announce an alert again.
// When the new page has alerts (e.g., an action redirects back with a new flash), they replace the old ones.
// Leaving the page or reloading it doesn't morph, so it clears the alerts.
// Attached to the body, so it covers every page.
export default class extends Controller {
  connect () {
    this.element.addEventListener('turbo:before-morph-element', this.preserveAlerts)
  }

  disconnect () {
    this.element.removeEventListener('turbo:before-morph-element', this.preserveAlerts)
  }

  preserveAlerts = (event) => {
    const { target, detail: { newElement } } = event
    if (target.id !== 'flash-alerts' || !newElement) return

    if (newElement.childElementCount === 0) event.preventDefault()
  }
}
