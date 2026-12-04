import { Autocomplete } from 'stimulus-autocomplete'

// Every suggestion, including those marked aria-disabled (a value already checked or excluded in the facet).
const OPTION_SELECTOR = "[role='option']"

// Long enough after clearing the status for screen readers to hear the same count again as a change.
const ANNOUNCE_DELAY = 100

// stimulus-autocomplete for a facet's search box.
// The base controller skips aria-disabled suggestions when navigating; here the arrow keys still move onto them,
// so screen readers hear them as unavailable. The base controller still refuses to pick them (click, Enter, Tab).
// The input is the combobox, so it (not the controller's element) carries aria-expanded.
// Each time the suggestions are replaced, the status (a polite live region) says how many there are.
export default class extends Autocomplete {
  static targets = [...Autocomplete.targets, 'status']
  static values = { ...Autocomplete.values, oneSuggestion: String, suggestions: String }

  disconnect () {
    clearTimeout(this.announceTimeout)
    super.disconnect()
  }

  get options () {
    return Array.from(this.resultsTarget.querySelectorAll(OPTION_SELECTOR))
  }

  // Gives every suggestion an id, so aria-activedescendant can point at a marked one.
  identifyOptions () {
    const prefix = this.resultsTarget.id || 'stimulus-autocomplete'
    this.resultsTarget.querySelectorAll(`${OPTION_SELECTOR}:not([id])`).forEach((option) => {
      option.id = `${prefix}-option-${Autocomplete.uniqOptionId++}`
    })
  }

  replaceResults (html) {
    super.replaceResults(html)
    this.announceCount(this.options.length)
  }

  hideAndRemoveOptions () {
    super.hideAndRemoveOptions()
    this.announceCount(0)
  }

  open () {
    super.open()
    this.moveExpandedToInput()
  }

  close () {
    super.close()
    this.moveExpandedToInput()
  }

  moveExpandedToInput () {
    this.inputTarget.setAttribute('aria-expanded', this.resultsShown ? 'true' : 'false')
    this.element.removeAttribute('aria-expanded')
  }

  // Clears the status, then (when there are suggestions) sets the count, so an unchanged count is still heard.
  announceCount (count) {
    if (!this.hasStatusTarget) return

    clearTimeout(this.announceTimeout)
    this.statusTarget.textContent = ''
    if (count === 0) return

    const message = count === 1 ? this.oneSuggestionValue : this.suggestionsValue.replace('%{count}', count)
    this.announceTimeout = setTimeout(() => { this.statusTarget.textContent = message }, ANNOUNCE_DELAY)
  }
}
