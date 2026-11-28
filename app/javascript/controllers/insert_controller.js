import { Controller } from "@hotwired/stimulus"

// The + above a part, or after the last one, opens the types under it. The part picked goes in before that part,
// or at the end. A second click on the same +, a click outside, Esc or picking a type closes it.
export default class extends Controller {
  static targets = [ "menu", "position" ]

  open(event) {
    const button = event.currentTarget
    const again = button === this.button && !this.menuTarget.hidden
    this.close()
    if (again) return

    const part = button.closest(".part")
    const position = part ? [ ...part.parentElement.querySelectorAll(":scope > .part") ].indexOf(part) + 1 : ""
    this.positionTargets.forEach((input) => input.value = position)
    this.button = button
    button.setAttribute("aria-expanded", "true")
    button.parentElement.classList.add("open")
    this.menuTarget.style.top = `${button.getBoundingClientRect().bottom - this.element.getBoundingClientRect().top + 6}px`
    this.menuTarget.hidden = false
  }

  close(event) {
    if (this.menuTarget.hidden) return
    this.menuTarget.hidden = true
    this.button.setAttribute("aria-expanded", "false")
    this.button.parentElement.classList.remove("open")
    if (event?.type === "keydown") this.button.focus()
  }

  closeOutside(event) {
    if (!this.menuTarget.contains(event.target) && !event.target.closest(".part-insert")) this.close()
  }
}
