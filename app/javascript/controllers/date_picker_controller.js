import { Controller } from '@hotwired/stimulus'
import createDatePicker from 'material/components/datepicker'

// Replaces a date text field (Elements::Forms::DateFieldComponent) with a Material docked date picker,
// which keeps typing the date and adds a calendar. The picker gets the field's name, value, and label
// (which gives the format), and Bootstrap's form classes so it looks like the other fields. The field is restored on
// disconnect, so that Turbo caches and re-renders the original markup.
export default class extends Controller {
  static targets = ['input', 'icon']
  static values = { format: String }

  connect () {
    const input = this.inputTarget
    const label = this.element.querySelector(`label[for="${input.id}"]`)

    this.originalNodes = [...this.element.children]
    this.picker = createDatePicker({
      name: input.name,
      value: input.value || undefined,
      label: label?.textContent.trim(),
      variant: 'docked',
      closeOnSelect: true,
      dateFormat: this.formatValue,
      prefix: 'mtrl'
    })
    this.applyBootstrapClasses(label)
    this.element.replaceChildren(this.picker.element)
  }

  disconnect () {
    this.picker?.destroy()
    this.picker = null
    this.element.replaceChildren(...this.originalNodes)
  }

  applyBootstrapClasses (label) {
    const element = this.picker.element
    // The label is styled as the gem's label for the field.
    element.querySelector('.mtrl-datepicker__label')?.classList.add(...(label?.classList || ['form-label']))
    const pickerInput = element.querySelector('.mtrl-datepicker__input')
    pickerInput?.classList.add('form-control')
    pickerInput?.removeAttribute('placeholder')
    if (pickerInput && this.inputTarget.pattern) pickerInput.pattern = this.inputTarget.pattern
    // The picker's help text repeats the format, which the label gives.
    const help = element.querySelector('.mtrl-datepicker__help')
    if (pickerInput && help) {
      const describedBy = pickerInput.getAttribute('aria-describedby')?.split(' ').filter((id) => id !== help.id)
      pickerInput.setAttribute('aria-describedby', describedBy.join(' '))
    }
    help?.remove()
    element.querySelector('.mtrl-datepicker__error')?.classList.add('invalid-feedback', 'd-block')

    const trigger = element.querySelector('.mtrl-datepicker__trigger')
    if (trigger && this.hasIconTarget) {
      trigger.classList.add('btn', 'btn-link')
      trigger.replaceChildren(this.iconTarget.content.cloneNode(true))
    }
  }
}
