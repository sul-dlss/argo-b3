import { Controller } from '@hotwired/stimulus'

const FIELD_SELECTOR = 'input, select, textarea'

// Manages the dynamic addition and removal of array items in the description editor.
// The editor is rendered in a tab pane of a tabbed form, outside its <form> element, so its fields are associated
// with the form by their form attribute. This sets that attribute on the fields rendered with the page and on those
// added later (from templates, or replaced by the JSON editor).
export default class extends Controller {
  static values = { formId: String }

  connect () {
    this.associateFields(this.element)
    this.observer = new window.MutationObserver((mutations) => {
      mutations.forEach((mutation) => {
        mutation.addedNodes.forEach((node) => {
          if (node.nodeType === window.Node.ELEMENT_NODE) this.associateFields(node)
        })
      })
    })
    this.observer.observe(this.element, { childList: true, subtree: true })
  }

  disconnect () {
    this.observer?.disconnect()
  }

  associateFields (element) {
    const fields = element.matches(FIELD_SELECTOR) ? [element] : element.querySelectorAll(FIELD_SELECTOR)
    fields.forEach((field) => field.setAttribute('form', this.formIdValue))
  }

  addItem (event) {
    event.preventDefault()
    const list = document.getElementById(event.currentTarget.dataset.listId)
    const template = document.getElementById(event.currentTarget.dataset.templateId)
    const row = template.content.cloneNode(true)
    this.renumber(row)
    list.appendChild(row)
  }

  // Each entry's fields are named with a 12-digit index (see DescriptionsHelper#description_row_index), so that
  // Rails doesn't merge entries. A copied template row would share its template's index, so it gets a new one,
  // also in the ids that its labels and JSON toggle refer to.
  renumber (row) {
    const named = row.querySelector('[name]')
    const oldIndex = named?.name.match(/\]\[(\d{12})\]/)?.[1]
    if (!oldIndex) return

    this.rowCount = (this.rowCount || 0) + 1
    const newIndex = String(Date.now() * 10 + (this.rowCount % 10)).slice(-12).padStart(12, '1')
    const attributes = ['name', 'id', 'for', 'href', 'aria-controls']
    row.querySelectorAll('*').forEach((element) => {
      attributes.forEach((attribute) => {
        const value = element.getAttribute(attribute)
        if (value?.includes(oldIndex)) element.setAttribute(attribute, value.replaceAll(oldIndex, newIndex))
      })
    })
  }

  removeItem (event) {
    event.preventDefault()
    event.currentTarget.closest('[data-item]').remove()
  }
}
