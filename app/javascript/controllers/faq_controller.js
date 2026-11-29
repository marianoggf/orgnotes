import { Controller } from "@hotwired/stimulus"

// The frequent questions: a click on a question shows its answer, already in the page, in place of the one showing.
// The address keeps it (#new_card), so a link to one question opens it.
export default class extends Controller {
  static targets = [ "link", "panel" ]

  connect() {
    const id = location.hash.slice(1)
    if (this.panelTargets.some(panel => panel.dataset.id === id)) this.open(id)
  }

  show(event) {
    event.preventDefault()
    const { id } = event.params
    this.open(id)
    history.replaceState(history.state, "", `#${id}`)
  }

  open(id) {
    this.panelTargets.forEach(panel => panel.classList.toggle("on", panel.dataset.id === id))
    this.linkTargets.forEach(link => link.classList.toggle("on", link.dataset.faqIdParam === id))
  }
}
