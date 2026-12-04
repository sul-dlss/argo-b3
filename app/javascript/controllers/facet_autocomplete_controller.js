import { Autocomplete } from 'stimulus-autocomplete'

// Every suggestion, including those marked aria-disabled (a value already checked or excluded in the facet).
const OPTION_SELECTOR = "[role='option']"

// The pick waiting to be announced, kept here since the results update replaces the search box and its controller.
let pendingPick = null

// Long enough after clearing the status for screen readers to hear the same count again as a change.
const ANNOUNCE_DELAY = 100

// stimulus-autocomplete for a facet's search box.
// The base controller skips aria-disabled suggestions when navigating; here the arrow keys still move onto them,
// so screen readers hear them as unavailable. The base controller still refuses to pick them (click, Enter, Tab).
// The input is the combobox, so it (not the controller's element) carries aria-expanded.
// Each time the suggestions are replaced, the status (a polite live region) says how many there are.
// Tab closes the suggestions without picking one. Picking a suggestion clears the box; once the results update,
// search-morph returns focus to the box, and the page status (a polite live region that the update doesn't
// replace) says which value was picked.
export default class extends Autocomplete {
  static targets = [...Autocomplete.targets, 'status']
  static values = { ...Autocomplete.values, oneSuggestion: String, picked: String, suggestions: String }

  // Replaces the base controller's, which picks the highlighted suggestion.
  onTabKeydown = () => {
    if (this.resultsShown) this.hideAndRemoveOptions()
  }

  commit (option) {
    if (option.getAttribute('aria-disabled') === 'true') return

    const label = option.getAttribute('data-autocomplete-label') || option.textContent.trim()
    super.commit(option)
    this.inputTarget.value = ''
    // Set after the base controller focuses the box, so only focus after the results update announces the pick.
    pendingPick = { inputId: this.inputTarget.id, message: this.pickedValue.replace('%{label}', label) }
  }

  // When the box gets focus after the results update.
  announcePick () {
    if (pendingPick?.inputId !== this.inputTarget.id) return

    const { message } = pendingPick
    pendingPick = null
    const pageStatus = document.getElementById('page-status')
    if (!pageStatus) return

    clearTimeout(this.pickTimeout)
    pageStatus.textContent = ''
    this.pickTimeout = setTimeout(() => { pageStatus.textContent = message }, ANNOUNCE_DELAY)
  }

  disconnect () {
    clearTimeout(this.announceTimeout)
    clearTimeout(this.pickTimeout)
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

  // The base controller opens the list even when no suggestions came back.
  replaceResults (html) {
    super.replaceResults(html)
    if (this.options.length === 0) {
      this.close()
      return
    }
    this.announceCount(this.options.length)
  }

  open () {
    super.open()
    this.moveExpandedToInput()
  }

  // Also clears the status, so it doesn't keep a count for a closed list.
  close () {
    super.close()
    this.moveExpandedToInput()
    this.announceCount(0)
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

    const message = count === 1 ? this.oneSuggestionValue : this.suggestionsValue.replace('%{count}', count.toLocaleString())
    this.announceTimeout = setTimeout(() => { this.statusTarget.textContent = message }, ANNOUNCE_DELAY)
  }
}
