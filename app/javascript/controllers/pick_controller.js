import { Controller } from "@hotwired/stimulus"

// The pick shown on Turbo's preview of the page, kept for the page itself that replaces it a moment later.
let previewed = null

// Shows one of its options, picked at random each time the page is shown, in place of the text the page came with.
// Going back to a page Turbo has seen draws it twice, its preview and then the page: both show the same pick, so the
// text doesn't change under the slide.
export default class extends Controller {
  static values = { options: Array }

  connect() {
    const options = this.optionsValue
    const pick = previewed ?? options[Math.floor(Math.random() * options.length)]
    previewed = document.documentElement.hasAttribute("data-turbo-preview") ? pick : null
    this.element.textContent = pick
    this.element.classList.add("picked")
  }
}
