import { Controller } from "@hotwired/stimulus"

// The welcome on the home page (decision 56). The sun rises with sunglasses, takes them off, looks at you and asks,
// then smiles while it waits. Its × saves the welcome as closed and the sun goes on: it teases, offers again, opens
// your menu and points at the frequent questions. Then it goes back to being the usual sun (or moon).
// The steps are classes on the header; the stylesheet moves everything.
export default class extends Controller {
  static targets = [ "sun", "point" ]
  static values = { faq: String }

  connect() {
    this.timers = []
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
      this.element.classList.add("is-up", "is-unglassed", "is-smiling")
      this.show("ask")
      return
    }
    this.show("none")
    this.later(50, () => this.element.classList.add("is-up"))
    this.later(1900, () => this.element.classList.add("is-unglassed"))
    this.later(2700, () => this.show("ask"))
    this.later(3400, () => this.element.classList.add("is-smiling"))
  }

  disconnect() {
    this.timers.forEach(clearTimeout)
    document.removeEventListener("click", this.finishOutside)
  }

  // The first ×: saved in the background, and the sun teases.
  close(event) {
    event.preventDefault()
    const form = event.target
    fetch(form.action, { method: "POST", body: new FormData(form), headers: { Accept: "application/json" } })
    this.show("tease")
  }

  next() {
    const step = this.element.dataset.showing
    if (step === "tease") this.show("regret")
    else if (step === "regret") this.openMenu()
    else if (step === "point") this.finish()
  }

  // After the click that got here is done, or the menu would take it as a click outside and close; and the sun
  // takes aim once the menu has finished coming in.
  openMenu() {
    this.later(0, () => this.element.querySelector(".me-btn").click())
    this.later(200, () => this.point())
  }

  point() {
    const menu = this.element.querySelector(".me-menu")
    const item = menu.querySelector(`a[href="${this.faqValue}"]`).getBoundingClientRect()
    const box = menu.getBoundingClientRect()
    const head = this.element.getBoundingClientRect()
    const face = this.sunTarget.querySelector(".sun-buddy-face").getBoundingClientRect()
    const arms = this.sunTarget.querySelector(".sun-buddy-arms").getBoundingClientRect()
    const radius = face.width / 2
    const x = box.left - 10 - (arms.right - face.left - radius)
    const y = item.top + item.height / 2 - (arms.top + arms.height / 2 - face.top - radius)
    const bubble = this.pointTarget.style

    if (x - radius > 8) {
      const scale = this.sunTarget.ownerSVGElement.getScreenCTM().a
      const dx = (x - face.left - radius) / scale
      const dy = (y - face.top - radius) / scale
      this.sunTarget.style.transform = `translate(${dx}px, ${dy}px)`
      this.element.classList.add("is-pointing")
      bubble.top = `${y + radius + 26 - head.top}px`
      bubble.right = `${head.right - x - 130}px`
    } else {
      bubble.top = `${box.bottom + 12 - head.top}px`
      bubble.right = `${head.right - box.right}px`
    }
    this.show("point")
    this.finishOutside = (event) => { if (!event.target.closest(".me-menu, .welcome")) this.finish() }
    document.addEventListener("click", this.finishOutside)
  }

  finish() {
    document.removeEventListener("click", this.finishOutside)
    this.element.querySelector(".me-menu").hidden = true
    this.element.querySelector(".me-btn").setAttribute("aria-expanded", "false")
    this.sunTarget.style.transform = ""
    this.element.classList.remove("is-pointing")
    this.element.classList.add("is-done")
    this.show("none")
  }

  show(bubble) {
    this.element.dataset.showing = bubble
  }

  later(ms, step) {
    this.timers.push(setTimeout(step, ms))
  }
}
