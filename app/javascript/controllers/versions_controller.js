import { Controller } from "@hotwired/stimulus"

// The card's history: picking a version shows it as it was, and "Volver a esta versión" goes to it. The card's own
// version can be seen, but there's nothing to go back to.
export default class extends Controller {
  static targets = [ "row", "pane", "form", "submit" ]

  pick({ params: { index } }) {
    this.rowTargets.forEach((row, i) => row.setAttribute("aria-pressed", i === index))
    this.paneTargets.forEach((pane, i) => pane.hidden = i !== index)
    const pane = this.paneTargets[index]
    this.formTarget.action = pane.dataset.url
    this.submitTarget.disabled = pane.dataset.current === "true"
  }
}
