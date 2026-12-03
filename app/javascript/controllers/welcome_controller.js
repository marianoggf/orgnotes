import { Controller } from "@hotwired/stimulus"

// The welcome on the home page (decision 56), played as steps: classes on the header that the stylesheet animates.
// The sun starts as the usual one, seen from behind; it turns round (sunglasses on), rises and grows, takes the
// glasses off, tilts its head looking at you, straightens up and asks, and a while later smiles. From the first moment
// until the usual sun is back, the page is dimmed under a light on the sun, so it never looks stuck.
// "Quizá luego" (or the hunter's "No se me cantan", decision 103): the welcome is saved as closed, the sun says it's
// fine (or teases), goes to your avatar in front of the mountains, presses it, unfolds the menu with its hands and
// points at the frequent questions, which glow a little but can't be clicked. Half a second later your answers come
// out (decision 102). "Ok": it hugs you, eyes closed happy. The hunter's "Tomatelas": it puts one hand away and raises
// its middle finger with the other until it's nearly home. It says its lines back,
// under it, then goes back the way it came, in front of the mountains, saying the hunter's last two on the way and
// once home; then the usual sun takes over. Until then a shield over the page leaves only the bubbles to click.
export default class extends Controller {
  static targets = [ "sun", "think", "point", "say" ]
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
    // Nor does a click on the bubbles that come once the sun holds your menu open (decision 104). The question's own
    // answers go on to the page, as Turbo needs its link's click.
    this.element.querySelectorAll(".welcome:not([data-bubble=ask])").forEach((bubble) => {
      bubble.addEventListener("click", (event) => event.stopPropagation())
    })
    this.dim()
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
      this.add("is-turned", "is-up", "is-unglassed", "is-smiling")
      this.show("ask")
      return
    }
    this.show("none")
    // Brisk, so it doesn't bore: the question comes at under 6 seconds (decision 113).
    this.play([
      [ 600, () => this.add("is-turned") ],
      [ 1650, () => this.add("is-up") ],
      [ 1200, () => this.add("is-unglassed") ],
      [ 900, () => this.add("is-tilted") ],
      [ 800, () => this.remove("is-tilted") ],
      // Once it has sized the hunter up, it thinks something of him first (decision 104), for as long as it takes to
      // read.
      ...(this.hasThinkTarget ? [ [ 700, () => this.think() ], [ 3000, () => this.show("ask") ] ] : [ [ 650, () => this.show("ask") ] ]),
      [ 1500, () => this.add("is-smiling") ]
    ])
  }

  // The thought stays beside the question for a while, then fades, without holding the rest up (decision 107).
  think() {
    this.add("is-thinking")
    this.play([ [ 4800, () => this.add("is-thought") ], [ 900, () => this.remove("is-thinking", "is-thought") ] ])
  }

  disconnect() {
    this.undim()
    this.timers.forEach(clearTimeout)
    this.shield.remove()
    window.removeEventListener("keydown", this.holdEscape, true)
  }

  // "Quizá luego", or the hunter's "No se me cantan": saved in the background, and the sun goes on by itself, on that
  // answer's path (decision 103).
  close(event) {
    event.preventDefault()
    this.element.dataset.path = event.params.path
    const form = event.target
    fetch(form.action, { method: "POST", body: new FormData(form), headers: { Accept: "application/json" } })
    this.show("tease")
    this.play([
      [ 2200, () => { this.show("none"); this.add("is-away", "is-front"); this.moveTo(this.avatar, 8) } ],
      [ 1500, () => this.add("is-reaching") ],
      [ 1200, () => { this.openMenu(); this.add("is-down"); this.moveTo(this.faqItem, -8) } ],
      [ 1400, () => this.pointAt() ]
    ])
  }

  // Until it's over, the page fades behind a shadow with a light on the sun, which follows it wherever it goes, and
  // so does what it says.
  dim() {
    const face = this.sunTarget.querySelector(".sun-buddy-face")
    const follow = () => {
      const box = face.getBoundingClientRect()
      this.element.style.setProperty("--sun-x", `${box.left + box.width / 2}px`)
      this.element.style.setProperty("--sun-y", `${box.top + box.height / 2}px`)
      this.element.style.setProperty("--sun-r", `${box.width / 2}px`)
      if (this.element.dataset.showing === "say") this.under(box)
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
    this.play([ [ 500, () => this.add("is-armed") ] ])
    window.addEventListener("keydown", this.holdEscape, true)
  }

  // Esc would close the menu by itself.
  holdEscape = (event) => {
    if (event.key !== "Escape") return
    event.preventDefault()
    event.stopImmediatePropagation()
  }

  // Your answer to its pointing, with what it does: a hug, its hands put away, or its middle finger up. It says its
  // lines back, one at a time, then goes back, saying one more on the way and one once home, if it has them.
  // Whatever the answer, it folds the menu away. The hunter's insults last a little longer, and from the second one
  // both its hands are up (decision 106).
  answer({ params: { lines, leaving, home, mood } }) {
    this.remove("is-armed")
    this.foldMenu()
    if (mood === "finger") this.add("is-one-handed", "is-flipping")
    else this.remove("is-reaching")
    if (mood === "hug") {
      this.add("is-happy")
      this.play([ [ 450, () => this.add("is-hug-open") ], [ 650, () => this.add("is-hugging") ] ])
    }
    const hold = mood === "finger" ? 3600 : 2800
    this.play([
      ...lines.map((line, i) => [ i ? hold : 0, () => { this.say(line); if (i && mood === "finger") this.add("is-double") } ]),
      [ mood === "hug" ? 3800 : hold, () => this.goBack(leaving, home) ]
    ])
  }

  // The unfolding played backwards, then the menu is closed.
  foldMenu() {
    this.add("is-folding")
    this.play([ [ 1400, () => { this.closeMenu(); this.remove("is-folding") } ] ])
  }

  // The start played backwards: glasses on, back between the mountains while it shrinks, and it turns its back.
  // The middle finger stays up until it's nearly home.
  goBack(leaving, home) {
    window.removeEventListener("keydown", this.holdEscape, true)
    this.closeMenu()
    this.show("none")
    this.remove("is-smiling", "is-unglassed", "is-happy", "is-hug-open", "is-hugging")
    if (!this.element.classList.contains("is-flipping")) this.remove("is-reaching")
    this.play([
      [ 1500, () => { this.add("is-returning"); this.sunTarget.style.transform = ""; this.remove("is-up"); if (leaving) this.say(leaving) } ],
      [ 1700, () => this.remove("is-reaching", "is-flipping", "is-one-handed", "is-double") ],
      [ 600, () => { this.remove("is-down", "is-away", "is-turned", "is-front"); if (home) this.say(home) } ],
      [ home ? 3800 : 2800, () => { this.show("none"); this.add("is-done"); this.undim(); this.shield.remove() } ]
    ])
  }

  // A line in the bubble under the sun, popping again for each.
  say(line) {
    this.sayTarget.querySelector("p").textContent = line
    this.show("none")
    this.sayTarget.offsetWidth
    this.show("say")
    this.under(this.sunTarget.querySelector(".sun-buddy-face").getBoundingClientRect())
  }

  // The bubble's tip under the middle of the sun.
  under(face) {
    const head = this.element.getBoundingClientRect()
    this.sayTarget.style.top = `${face.bottom + 16 - head.top}px`
    this.sayTarget.style.right = `${head.right - face.left - face.width / 2 - 96}px`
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
