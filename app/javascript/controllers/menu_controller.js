import { Controller } from "@hotwired/stimulus"

// The small menu under your avatar. A click outside or Esc closes it.
export default class extends Controller {
  static targets = [ "button", "menu" ]

  toggle() {
    this.menuTarget.hidden ? this.open() : this.close()
  }

  open() {
    this.menuTarget.hidden = false
    this.buttonTarget.setAttribute("aria-expanded", "true")
  }

  close(event) {
    if (this.menuTarget.hidden) return
    this.menuTarget.hidden = true
    this.buttonTarget.setAttribute("aria-expanded", "false")
    if (event?.type === "keydown") this.buttonTarget.focus()
  }

  closeOutside(event) {
    if (!this.element.contains(event.target)) this.close()
  }
}
