import { Autocomplete } from 'stimulus-autocomplete'

// Every suggestion, including those marked aria-disabled (a value already checked or excluded in the facet).
const OPTION_SELECTOR = "[role='option']"

// stimulus-autocomplete for a facet's search box.
// The base controller skips aria-disabled suggestions when navigating; here the arrow keys still move onto them,
// so screen readers hear them as unavailable. The base controller still refuses to pick them (click, Enter, Tab).
export default class extends Autocomplete {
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
}
