import { Controller } from "@hotwired/stimulus"

// Brings a fresh element into view: a topic just saved (after Turbo has done its own scrolling), or a block just
// added, which also takes the focus.
export default class extends Controller {
  static values = { focus: Boolean }

  connect() {
    if (this.focusValue) {
      this.element.scrollIntoView({ block: "nearest", behavior: "smooth" })
      this.element.querySelector("textarea, input:not([type=checkbox]):not([type=hidden]):not([type=file])")?.focus({ preventScroll: true })
    } else {
      setTimeout(() => this.element.scrollIntoView({ block: "center" }), 50)
    }
  }
}
