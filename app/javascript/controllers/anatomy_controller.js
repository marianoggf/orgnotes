import { Controller } from "@hotwired/stimulus"

// The parts of a card in the frequent questions: pointing at a part's chip or at the part itself lights both, and
// the part shows what it is for.
export default class extends Controller {
  show({ currentTarget }) {
    this.light(currentTarget.dataset.part)
  }

  hide() {
    this.light(null)
  }

  light(part) {
    this.element.querySelectorAll("[data-part]").forEach(el => el.classList.toggle("on", el.dataset.part === part))
  }
}
