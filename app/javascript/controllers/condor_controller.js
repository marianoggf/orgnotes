import { Controller } from "@hotwired/stimulus"

// The landscape behind every page (decision 66): sends the condor up now and then, moves it out of the pointer's
// way, and keeps every animation in the landscape going from one page to the next.
//
// The landscape is permanent, so Turbo carries the same element over, but the browser starts its animations again
// when it's moved. Its clock lives on the element, and on each connect every animation is put back where it was.
const MIN_WAIT = 3 * 60_000, MAX_WAIT = 7 * 60_000
const REACH = 120, FLEE = 70, BACK = 18, FAR = 150

export default class extends Controller {
  static targets = [ "dodge", "bird" ]
  static values = { first: Number }

  connect() {
    this.clock = this.element.condorClock ||= { epoch: Date.now(), due: null, flight: null }
    this.sync()
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) return

    this.offset = { x: 0, y: 0 }
    this.velocity = { x: 0, y: 0 }
    this.watch = (event) => this.follow(event)
    document.addEventListener("pointermove", this.watch)

    if (this.clock.flight) this.waitToLand()
    else this.schedule(this.clock.due ? this.clock.due - Date.now() : this.firstValue * 1000 || null)
  }

  disconnect() {
    clearTimeout(this.timer)
    cancelAnimationFrame(this.frame)
    this.frame = null
    document.removeEventListener("pointermove", this.watch)
  }

  sync() {
    const now = Date.now()
    this.element.getAnimations({ subtree: true }).forEach((animation) => {
      const flying = animation.animationName?.startsWith("condor-")
      if (flying && !this.clock.flight) return
      animation.currentTime = now - (flying ? this.clock.flight : this.clock.epoch)
    })
  }

  schedule(wait) {
    wait ??= MIN_WAIT + Math.random() * (MAX_WAIT - MIN_WAIT)
    this.clock.due = Date.now() + wait
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.fly(), Math.max(0, wait))
  }

  fly() {
    this.clock.due = null
    this.clock.flight = Date.now()
    this.element.classList.add("is-flying")
    this.waitToLand()
  }

  waitToLand() {
    this.element.classList.add("is-flying")
    this.sync()
    const flight = this.birdTarget.getAnimations().find((animation) => animation.animationName === "condor-pos")
    if (!flight) return this.land()

    flight.finished.then(() => { if (flight.playState === "finished") this.land() }, () => {})
  }

  land() {
    this.clock.flight = null
    this.element.classList.remove("is-flying")
    this.settle()
    this.schedule()
  }

  // Flying away from the pointer: while it's near, the condor keeps veering off, with some inertia, tilting a little
  // as it climbs or drops, at most 70 px a second and 150 px off its path. Once the pointer is gone it drifts back.
  follow(event) {
    this.pointer = { x: event.clientX, y: event.clientY }
    if (this.clock.flight && !this.frame) {
      this.last = null
      this.frame = requestAnimationFrame((now) => this.step(now))
    }
  }

  step(now) {
    this.frame = null
    if (!this.clock.flight) return

    const dt = Math.min(0.05, (now - (this.last ?? now)) / 1000)
    this.last = now
    const want = this.urge()
    const ease = 1 - Math.exp(-dt * 2.5)
    this.velocity.x += (want.x - this.velocity.x) * ease
    this.velocity.y += (want.y - this.velocity.y) * ease
    this.offset.x += this.velocity.x * dt
    this.offset.y += this.velocity.y * dt
    const far = Math.hypot(this.offset.x, this.offset.y)
    if (far > FAR) { this.offset.x *= FAR / far; this.offset.y *= FAR / far }

    const still = Math.hypot(this.offset.x, this.offset.y) < 0.3 && Math.hypot(this.velocity.x, this.velocity.y) < 0.3
    if (still && !want.x && !want.y) return this.settle()

    this.place()
    this.frame = requestAnimationFrame((time) => this.step(time))
  }

  urge() {
    const box = this.birdTarget.getBoundingClientRect()
    if (box.width && this.pointer) {
      const dx = box.left + box.width / 2 - this.pointer.x, dy = box.top + box.height / 2 - this.pointer.y
      const distance = Math.hypot(dx, dy) || 1
      if (distance < REACH) {
        const urge = FLEE * Math.sqrt(1 - distance / REACH)
        return { x: (dx / distance) * urge, y: (dy / distance) * urge - urge * 0.2 }
      }
    }
    const away = Math.hypot(this.offset.x, this.offset.y)
    if (!away) return { x: 0, y: 0 }

    const speed = Math.min(BACK, away * 0.5)
    return { x: (-this.offset.x / away) * speed, y: (-this.offset.y / away) * speed }
  }

  // The offset is in screen pixels; the drawing's units are the landscape's viewBox (1600 wide, sliced to cover).
  place() {
    const svg = this.dodgeTarget.ownerSVGElement.getBoundingClientRect()
    const scale = Math.max(svg.width / 1600, svg.height / 140)
    const box = this.dodgeTarget.getBBox()
    const tilt = Math.max(-7, Math.min(7, this.velocity.y * 0.12))
    this.dodgeTarget.style.transformOrigin = `${box.x + box.width / 2}px ${box.y + box.height / 2}px`
    this.dodgeTarget.style.transform =
      `translate(${this.offset.x / scale}px, ${this.offset.y / scale}px) rotate(${tilt}deg)`
  }

  settle() {
    this.offset = { x: 0, y: 0 }
    this.velocity = { x: 0, y: 0 }
    cancelAnimationFrame(this.frame)
    this.frame = null
    this.dodgeTarget.style.transform = ""
  }
}
