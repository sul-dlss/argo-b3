import { Controller } from '@hotwired/stimulus'

// Scrolls its element into view once the page has loaded, e.g., a report generated below its form.
// (Turbo follows a redirect with fetch, which drops a URL fragment such as #report, so an anchor can't do this.)
export default class extends Controller {
  connect () {
    // A Turbo cache snapshot is replaced by the real page, which scrolls itself.
    if (document.documentElement.hasAttribute('data-turbo-preview')) return
    // Going back, Turbo restores the scroll position the user left.
    if (document.documentElement.getAttribute('data-turbo-visit-direction') === 'back') return

    // Turbo scrolls a new page to the top as it renders it, so scroll only once it has loaded.
    this.scroll = () => this.element.scrollIntoView({ block: 'start' })
    document.addEventListener('turbo:load', this.scroll, { once: true })
  }

  disconnect () {
    document.removeEventListener('turbo:load', this.scroll)
  }
}
