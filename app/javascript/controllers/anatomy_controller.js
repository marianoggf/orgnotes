import { Controller } from "@hotwired/stimulus"

// The parts of a card in the frequent questions: pointing at a part's chip or at the part itself lights both, and
// the part shows what it is for. Clicking a chip scrolls its part, with its tip, into view under the sticky chips.
export default class extends Controller {
  show({ currentTarget }) {
    this.light(currentTarget.dataset.part)
  }

  reveal({ currentTarget: chip }) {
    this.light(chip.dataset.part)
    const part = this.element.querySelector(`.faq-anatomy-part[data-part="${chip.dataset.part}"]`)
    const chips = chip.parentElement.getBoundingClientRect(), box = part.getBoundingClientRect()
    const top = box.top - part.querySelector(".faq-anatomy-tip").offsetHeight - 16, floor = Math.max(chips.bottom, 0)
    if (top < floor) window.scrollBy({ top: top - floor, behavior: "smooth" })
    else if (box.bottom > innerHeight) window.scrollBy({ top: Math.min(box.bottom - innerHeight + 16, top - floor), behavior: "smooth" })
  }

  hide() {
    this.light(null)
  }

  light(part) {
    this.element.querySelectorAll("[data-part]").forEach(el => el.classList.toggle("on", el.dataset.part === part))
  }
}
