import { Controller } from '@hotwired/stimulus'
import createDatePicker from 'material/components/datepicker'

// Replaces a date text field (Elements::Forms::DateFieldComponent) with a Material docked date picker,
// which keeps typing the date and adds a calendar. The picker gets the field's name, value, label, and
// help text, and Bootstrap's form classes so it looks like the other fields. The field is restored on
// disconnect, so that Turbo caches and re-renders the original markup.
export default class extends Controller {
  static targets = ['input', 'icon']
  static values = { format: String }

  connect () {
    const input = this.inputTarget
    const label = this.element.querySelector(`label[for="${input.id}"]`)
    const helpText = document.getElementById(`${input.id}_help`)

    this.originalNodes = [...this.element.children]
    this.picker = createDatePicker({
      name: input.name,
      value: input.value || undefined,
      label: label?.textContent.trim(),
      supportingText: helpText?.textContent.trim(),
      variant: 'docked',
      closeOnSelect: true,
      dateFormat: this.formatValue,
      prefix: 'mtrl'
    })
    this.applyBootstrapClasses()
    this.element.replaceChildren(this.picker.element)
  }

  disconnect () {
    this.picker?.destroy()
    this.picker = null
    this.element.replaceChildren(...this.originalNodes)
  }

  applyBootstrapClasses () {
    const element = this.picker.element
    element.querySelector('.mtrl-datepicker__label')?.classList.add('form-label', 'fw-bold')
    const pickerInput = element.querySelector('.mtrl-datepicker__input')
    pickerInput?.classList.add('form-control')
    pickerInput?.removeAttribute('placeholder')
    if (pickerInput && this.inputTarget.pattern) pickerInput.pattern = this.inputTarget.pattern
    // As the gem's fields do, the help text is above the field.
    const help = element.querySelector('.mtrl-datepicker__help')
    help?.classList.add('form-text', 'mt-0', 'mb-1')
    if (help) element.querySelector('.mtrl-datepicker__anchor')?.before(help)
    element.querySelector('.mtrl-datepicker__error')?.classList.add('invalid-feedback', 'd-block')

    const trigger = element.querySelector('.mtrl-datepicker__trigger')
    if (trigger && this.hasIconTarget) {
      trigger.classList.add('btn', 'btn-link')
      trigger.replaceChildren(this.iconTarget.content.cloneNode(true))
    }
  }
}
