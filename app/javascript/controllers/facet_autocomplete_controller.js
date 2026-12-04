import { Autocomplete } from 'stimulus-autocomplete'

// Every suggestion, including those marked aria-disabled (a value already checked or excluded in the facet).
const OPTION_SELECTOR = "[role='option']"

// A row saying nothing matches or that matches are cut off. Not an option, so it can't be reached or picked.
const MESSAGE_SELECTOR = '[data-facet-search-message]'

// Long enough after clearing a status for screen readers to hear the same text again as a change.
const ANNOUNCE_DELAY = 100

// The pick waiting to be announced, and the page status's pending text. Kept here, outside any controller, since
// the results update replaces the search box and its controller.
let pendingPick = null
let pickTimeout = null

// Announces a pick only when focus next goes to its box (search-morph returning focus once the results update).
// Focus going anywhere else (e.g., the facet's toggle, or wherever the user moved it) drops the pick.
document.addEventListener('focusin', (event) => {
  if (!pendingPick) return

  const { inputId, message } = pendingPick
  pendingPick = null
  if (event.target.id !== inputId) return

  const pageStatus = document.getElementById('page-status')
  if (!pageStatus) return

  clearTimeout(pickTimeout)
  pageStatus.textContent = ''
  pickTimeout = setTimeout(() => { pageStatus.textContent = message }, ANNOUNCE_DELAY)
})
// A failed search drops the pick. Capturing, so this runs before search-morph returns focus to the box.
document.addEventListener('turbo:fetch-request-error', () => { pendingPick = null }, true)

// stimulus-autocomplete for a facet's search box.
// The base controller skips aria-disabled suggestions when navigating; here the arrow keys still move onto them,
// so screen readers hear them as unavailable. The base controller still refuses to pick them (click, Enter).
// The input is the combobox, so it (not the controller's element) carries aria-expanded.
// Each time the suggestions are replaced, the status (a polite live region) says how many there are, followed by
// the message row's text, if any (e.g., that nothing matches, or that matches are cut off).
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
    pendingPick = { inputId: this.inputTarget.id, message: this.pickedValue.replace('%{label}', () => label) }
  }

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

  // The base controller opens the list even when nothing came back; a message row alone keeps it open.
  replaceResults (html) {
    super.replaceResults(html)
    // The base controller doesn't reopen a list that is already open, so update aria-expanded for the new results.
    this.moveExpandedToInput()
    const message = this.resultsTarget.querySelector(MESSAGE_SELECTOR)?.textContent?.trim()
    if (this.options.length === 0 && !message) {
      this.close()
      return
    }
    this.announceCount(this.options.length, message)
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

  // A list showing only a message row is collapsed to screen readers, which hear the message through the status
  // rather than as an open, empty list.
  moveExpandedToInput () {
    const expanded = this.resultsShown && this.options.length > 0
    this.inputTarget.setAttribute('aria-expanded', expanded ? 'true' : 'false')
    this.element.removeAttribute('aria-expanded')
  }

  // Clears the status, then (when there are suggestions or a message) sets the count and message, so an unchanged
  // status is still heard.
  announceCount (count, message) {
    if (!this.hasStatusTarget) return

    clearTimeout(this.announceTimeout)
    this.statusTarget.textContent = ''
    // e.g., "25 suggestions. Showing the first 25 matches."
    const announcement = [this.countAnnouncement(count), message].filter(Boolean).join('. ')
    if (!announcement) return

    this.announceTimeout = setTimeout(() => { this.statusTarget.textContent = announcement }, ANNOUNCE_DELAY)
  }

  // Nothing when there are no suggestions.
  countAnnouncement (count) {
    if (count === 0) return null

    return count === 1 ? this.oneSuggestionValue : this.suggestionsValue.replace('%{count}', count.toLocaleString())
  }
}
