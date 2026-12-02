import { Controller } from "@hotwired/stimulus"

// Shows one of its options, picked at random each time the page is shown, in place of the text the page came with.
export default class extends Controller {
  static values = { options: Array }

  connect() {
    const options = this.optionsValue
    this.element.textContent = options[Math.floor(Math.random() * options.length)]
    this.element.classList.add("picked")
  }
}
