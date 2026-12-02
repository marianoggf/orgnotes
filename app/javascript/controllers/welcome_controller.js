import { Controller } from "@hotwired/stimulus"

// The welcome on the home page (decision 56), played as steps: classes on the header that the stylesheet animates.
// The sun starts as the usual one, seen from behind; it turns round (sunglasses on), rises and grows, takes the
// glasses off, tilts its head looking at you, straightens up and asks, and a while later smiles. From the first moment
// until you answer, the page is dimmed under a light on the sun, so it never looks stuck.
// The ×: the welcome is saved as closed, the sun teases, goes to your avatar, presses it, and points at the frequent
// questions in the menu. 3 seconds later the only things you can click are that menu item and the bubble's ×, which
// sends the sun back the way it came; then the usual sun takes over. Until then a shield over the page, menu
// included, leaves only the bubbles to click.
export default class extends Controller {
  static targets = [ "sun", "point" ]
  static values = { faq: String }

  // The arms reach this far right of the sun's centre, in the drawing's units.
  static reach = 106

  connect() {
    this.timers = []
    this.shield = document.createElement("div")
    this.shield.className = "welcome-shield"
    // A click on it never reaches the page: the menu would take it as a click outside and close.
    this.shield.addEventListener("click", (event) => event.stopPropagation())
    this.element.append(this.shield)
    this.dim()
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
      this.add("is-turned", "is-up", "is-unglassed", "is-smiling")
      this.show("ask")
      return
    }
    this.show("none")
    this.play([
      [ 1200, () => this.add("is-turned") ],
      [ 3300, () => this.add("is-up") ],
      [ 2400, () => this.add("is-unglassed") ],
      [ 1800, () => this.add("is-tilted") ],
      [ 1600, () => this.remove("is-tilted") ],
      [ 1300, () => this.show("ask") ],
      [ 3000, () => this.add("is-smiling") ]
    ])
  }

  disconnect() {
    this.undim()
    this.timers.forEach(clearTimeout)
    this.shield.remove()
    window.removeEventListener("keydown", this.holdEscape, true)
  }

  // The first ×: saved in the background, and the sun goes on by itself.
  close(event) {
    event.preventDefault()
    const form = event.target
    fetch(form.action, { method: "POST", body: new FormData(form), headers: { Accept: "application/json" } })
    this.undim()
    this.show("tease")
    this.play([
      [ 2200, () => { this.show("none"); this.add("is-away"); this.moveTo(this.avatar, 8) } ],
      [ 1500, () => this.add("is-reaching") ],
      [ 1200, () => { this.openMenu(); this.add("is-down"); this.moveTo(this.faqItem, -8) } ],
      [ 1400, () => this.pointAt() ]
    ])
  }

  // Until you answer, the page fades behind a shadow with a light on the sun, which follows it as it rises.
  dim() {
    const face = this.sunTarget.querySelector(".sun-buddy-face")
    const follow = () => {
      const box = face.getBoundingClientRect()
      this.element.style.setProperty("--sun-x", `${box.left + box.width / 2}px`)
      this.element.style.setProperty("--sun-y", `${box.top + box.height / 2}px`)
      this.element.style.setProperty("--sun-r", `${box.width / 2}px`)
      this.following = requestAnimationFrame(follow)
    }
    follow()
    requestAnimationFrame(() => this.add("is-dimmed"))
  }

  undim() {
    cancelAnimationFrame(this.following)
    this.remove("is-dimmed")
  }

  get avatar() {
    return this.element.querySelector(".me-btn").getBoundingClientRect()
  }

  get faqItem() {
    const menu = this.element.querySelector(".me-menu").getBoundingClientRect()
    const item = this.element.querySelector(`.me-menu a[href="${this.faqValue}"]`).getBoundingClientRect()
    return { left: menu.left, top: item.top, height: item.height }
  }

  // Puts the sun so its hands end at the left edge of the box, at its middle, plus a nudge to the right.
  moveTo(box, nudge) {
    const svg = this.sunTarget.ownerSVGElement
    const scale = svg.getScreenCTM().a
    const face = this.sunTarget.querySelector(".sun-buddy-face").getBoundingClientRect()
    const [ x, y ] = this.offset()
    const centerX = face.left + face.width / 2 - x * scale
    const centerY = face.top + face.height / 2 - y * scale
    const toX = box.left + nudge - this.constructor.reach * scale
    const toY = box.top + box.height / 2
    this.sunTarget.style.transform = `translate(${(toX - centerX) / scale}px, ${(toY - centerY) / scale}px)`
    this.spot = { x: toX, y: toY, radius: face.width / 2 }
  }

  // Where the sun already is, moved, in the drawing's units.
  offset() {
    const match = this.sunTarget.style.transform.match(/translate\((-?[\d.]+)px, (-?[\d.]+)px\)/)
    return match ? [ parseFloat(match[1]), parseFloat(match[2]) ] : [ 0, 0 ]
  }

  openMenu() {
    const menu = this.element.querySelector(".me-menu")
    menu.hidden = false
    this.element.querySelector(".me-btn").setAttribute("aria-expanded", "true")
  }

  closeMenu() {
    this.element.querySelector(".me-menu").hidden = true
    this.element.querySelector(".me-btn").setAttribute("aria-expanded", "false")
  }

  pointAt() {
    const head = this.element.getBoundingClientRect()
    const { x, y, radius } = this.spot
    this.pointTarget.style.top = `${y + radius + 26 - head.top}px`
    this.pointTarget.style.right = `${head.right - x - 130}px`
    this.show("point")
    this.play([ [ 3000, () => this.add("is-armed") ] ])
    window.addEventListener("keydown", this.holdEscape, true)
  }

  // Esc would close the menu by itself.
  holdEscape = (event) => {
    if (event.key !== "Escape") return
    event.preventDefault()
    event.stopImmediatePropagation()
  }

  // The start played backwards: glasses on, back between the mountains while it shrinks, and it turns its back.
  goBack() {
    this.remove("is-armed")
    window.removeEventListener("keydown", this.holdEscape, true)
    this.closeMenu()
    this.show("none")
    this.remove("is-reaching", "is-smiling", "is-unglassed")
    this.play([
      [ 1500, () => { this.add("is-returning"); this.sunTarget.style.transform = ""; this.remove("is-up") } ],
      [ 2300, () => this.remove("is-down", "is-away", "is-turned") ],
      [ 2800, () => { this.add("is-done"); this.shield.remove() } ]
    ])
  }

  // Runs each step that many milliseconds after the one before.
  play(steps) {
    let at = 0
    steps.forEach(([ wait, step ]) => {
      at += wait
      this.timers.push(setTimeout(step, at))
    })
  }

  show(bubble) {
    this.element.dataset.showing = bubble
  }

  add(...classes) {
    this.element.classList.add(...classes)
  }

  remove(...classes) {
    this.element.classList.remove(...classes)
  }
}
