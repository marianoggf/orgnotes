import { Controller } from "@hotwired/stimulus"

// A small menu: under your avatar, the bell beside it, or the card form's three dots. A click outside it and its
// button, or Esc, closes it: the bell sits in the avatar's capsule, and opening one closes the other.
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
    if (!this.menuTarget.contains(event.target) && !this.buttonTarget.contains(event.target)) this.close()
  }
}
