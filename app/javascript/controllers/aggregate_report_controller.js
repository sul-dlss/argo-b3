import { Controller } from '@hotwired/stimulus'

// Enables the aggregate report form's submit button only once at least one section is checked.
export default class extends Controller {
  static targets = ['section', 'submit']

  connect () {
    this.updateSubmit()
  }

  updateSubmit () {
    this.submitTarget.disabled = !this.sectionTargets.some((section) => section.checked)
  }
}
