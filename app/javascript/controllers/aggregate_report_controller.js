import { Controller } from '@hotwired/stimulus'

// Enables the aggregate report form's submit button only once at least one section is checked and the source is
// filled in (i.e., the druid list, when that is the source, is not blank).
export default class extends Controller {
  static targets = ['druidsRadio', 'druidListInput', 'section', 'submit']

  connect () {
    this.updateSubmit()
  }

  updateSubmit () {
    this.submitTarget.disabled = !this.valid()
  }

  valid () {
    const sectionChecked = this.sectionTargets.some((section) => section.checked)
    const noDruids = this.druidsRadioTarget.checked && this.druidListInputTarget.value.trim() === ''
    return sectionChecked && !noDruids
  }
}
