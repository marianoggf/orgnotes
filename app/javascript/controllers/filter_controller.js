import { Controller } from "@hotwired/stimulus"

// Narrows a list down as you type: keeps the items whose text has what's typed, and says so when none is left.
export default class extends Controller {
  static targets = [ "input", "item", "list", "empty" ]

  filter() {
    const typed = this.inputTarget.value.trim()
    const query = typed.toLowerCase()
    let shown = 0
    for (const item of this.itemTargets) {
      item.hidden = Boolean(query) && !item.dataset.filterText.includes(query)
      if (!item.hidden) shown++
    }
    this.listTarget.hidden = !shown
    this.emptyTarget.hidden = Boolean(shown)
    this.emptyTarget.textContent = this.emptyTarget.dataset.message.replace("%{query}", typed)
  }

  // Enter doesn't start a new line in the box: there's nothing to send, it narrows down as you type.
  stay(event) {
    event.preventDefault()
  }
}
