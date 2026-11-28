import { Controller } from "@hotwired/stimulus"

// The footer's modal: once it has said thanks, closing it brings back the empty form, ready for the next one.
// A dialog's close event doesn't bubble, so it's caught on its way down.
export default class extends Controller {
  connect() {
    this.blank = this.element.querySelector("#feedback_form").outerHTML
    this.reset = () => {
      const current = this.element.querySelector("#feedback_form")
      if (current.tagName !== "FORM") current.outerHTML = this.blank
    }
    this.element.addEventListener("close", this.reset, true)
  }

  disconnect() {
    this.element.removeEventListener("close", this.reset, true)
  }
}
