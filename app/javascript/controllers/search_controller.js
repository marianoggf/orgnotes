import { Controller } from "@hotwired/stimulus"

// The box over an organization's cards. Nothing happens as you type or speak: what's written is sent with Enter,
// Claude picks the cards it means, and its picks take the list's place. Emptying the box brings the list back.
export default class extends Controller {
  static targets = [ "form", "input", "list", "results" ]

  // Enter sends; it never starts a new line.
  enter(event) {
    if (event.isComposing) return
    event.preventDefault()
    this.formTarget.requestSubmit()
  }

  send(event) {
    if (!this.inputTarget.value.trim()) {
      event.preventDefault()
      return this.clear()
    }
    this.field.classList.add("working")
  }

  stop() {
    this.field.classList.remove("working")
  }

  // The picks the server just put in.
  resultsTargetConnected() {
    this.stop()
    this.listTarget.hidden = true
  }

  typed() {
    if (!this.inputTarget.value.trim()) this.clear()
  }

  clear() {
    if (this.hasResultsTarget) this.resultsTarget.remove()
    this.listTarget.hidden = false
  }

  get field() {
    return this.formTarget.querySelector(".ai-field")
  }
}
