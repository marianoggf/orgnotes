import { Controller } from "@hotwired/stimulus"

// Copies a text to the clipboard when pressed, and says so for a moment: the marketplace's address, between the
// question about Claude's two videos.
export default class extends Controller {
  static values = { text: String }

  async copy() {
    await navigator.clipboard.writeText(this.textValue)
    this.element.classList.add("copied")
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.element.classList.remove("copied"), 1800)
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}
