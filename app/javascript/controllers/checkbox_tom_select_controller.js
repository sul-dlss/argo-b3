import { Controller } from '@hotwired/stimulus'
import TomSelect from 'tom-select'
import MorphableTomSelect from 'controllers/morphable_tom_select'

// The value of the Select all option, which is never an item, so it is not submitted.
const SELECT_ALL = '\u0000select-all'

// Connects a multiple select to Tom Select, with a checkbox for each option.
// Rather than listing the selected options, the control holds only the filter input and the number of selected
// options is shown below it. The first option, Select all, selects every option, or none if all are selected.
// Set the selectAll value to false to omit the Select all option.
export default class extends Controller {
  static values = { selectAll: { type: Boolean, default: true } }

  connect () {
    this.morphable = new MorphableTomSelect(this.element, {
      build: () => this.build(),
      destroy: (tomSelect) => this.destroyRetainingSelection(tomSelect),
      companions: () => [this.footer]
    })
    this.morphable.connect()
  }

  build () {
    this.tomSelect = new TomSelect(this.element, {
      plugins: ['checkbox_options', 'no_backspace_delete'],
      create: false,
      maxItems: null,
      // List every option, rather than Tom Select's default of the first 50.
      maxOptions: null,
      hideSelected: false,
      closeAfterSelect: false,
      placeholder: 'Type to filter',
      render: {
        // Selected options are summarized by the count, so the items are not displayed.
        item: () => '<div class="d-none"></div>',
        option: (data, escape) => `<div>${escape(data.label ?? data.text)}</div>`
      }
    })

    if (this.selectAllValue) this.addSelectAll()
    this.exposeSelection()
    this.buildFooter()
    this.tomSelect.on('change', this.updateCount)
    this.updateCount()
    return this.tomSelect
  }

  // Select all is listed first and toggled like the other options. Its text is empty, so typing to filter hides it.
  addSelectAll () {
    this.tomSelect.addOption({ value: SELECT_ALL, text: '', label: 'Select all', $order: -1 })
    const onOptionSelect = this.tomSelect.onOptionSelect
    this.tomSelect.hook('instead', 'onOptionSelect', (event, option) => {
      if (option.dataset.value !== SELECT_ALL) return onOptionSelect.call(this.tomSelect, event, option)

      event?.preventDefault()
      if (this.allSelected()) {
        this.tomSelect.clear()
      } else {
        this.tomSelect.setValue(this.values())
      }
      this.tomSelect.refreshOptions(false)
    })
  }

  // The option values, without Select all.
  values () {
    return Object.keys(this.tomSelect.options).filter((value) => value !== SELECT_ALL)
  }

  allSelected () {
    return this.tomSelect.items.length === this.values().length
  }

  // Tom Select marks the highlighted option as aria-selected, so screen readers announce every option as selected.
  // Instead, the listbox is multiselectable and aria-selected follows the selection (the highlighted option is
  // identified by aria-activedescendant). The checkboxes only show the selection, so they are hidden from screen readers.
  exposeSelection () {
    this.tomSelect.dropdown_content.setAttribute('aria-multiselectable', 'true')
    for (const method of ['setActiveOption', 'clearActiveOption', 'refreshOptions']) {
      this.tomSelect.hook('after', method, this.updateSelectedOptions)
    }
    this.tomSelect.on('item_add', this.updateSelectedOptions)
    this.tomSelect.on('item_remove', this.updateSelectedOptions)
  }

  updateSelectedOptions = () => {
    this.tomSelect.dropdown_content.querySelectorAll('[role="option"]').forEach((option) => {
      const isSelectAll = option.dataset.value === SELECT_ALL
      const selected = isSelectAll ? this.allSelected() : this.tomSelect.items.includes(option.dataset.value)
      option.setAttribute('aria-selected', selected.toString())
      const checkbox = option.querySelector('input[type="checkbox"]')
      if (!checkbox) return

      checkbox.setAttribute('aria-hidden', 'true')
      checkbox.tabIndex = -1
      if (isSelectAll) {
        checkbox.checked = selected
        checkbox.indeterminate = !selected && this.tomSelect.items.length > 0
      }
    })
  }

  // The count follows the control, outside the dropdown, so it is visible while the dropdown is closed. It describes
  // the input and announces changes (e.g., after Select all).
  buildFooter () {
    this.footer?.remove()
    this.footer = document.createElement('div')
    this.footer.classList.add('ts-footer', 'form-text')

    this.count = document.createElement('span')
    this.count.id = `${this.tomSelect.inputId}-count`
    this.count.classList.add('ts-count')
    this.count.setAttribute('aria-live', 'polite')
    this.footer.append(this.count)

    const describedBy = [this.element.getAttribute('aria-describedby'), this.count.id].filter(Boolean).join(' ')
    this.tomSelect.control_input.setAttribute('aria-describedby', describedBy)
    this.tomSelect.wrapper.after(this.footer)
  }

  disconnect () {
    this.morphable.disconnect()
  }

  // Destroying Tom Select restores the select's original options, so the selected values are reapplied.
  // This retains the selection when the select is moved, e.g., as a Turbo permanent element.
  destroyRetainingSelection (tomSelect) {
    const values = tomSelect.getValue()
    tomSelect.destroy()
    this.footer?.remove()
    this.footer = null
    Array.from(this.element.options).forEach((option) => {
      option.selected = values.includes(option.value)
    })
  }

  updateCount = () => {
    this.count.textContent = `${this.tomSelect.items.length} of ${this.values().length} selected`
  }
}
