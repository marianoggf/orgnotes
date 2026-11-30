import { Controller } from "@hotwired/stimulus"

// The landscape behind every page (decision 66): sends the condor up now and then, has it beat its wings and fly away
// from the pointer, sends a shooting star across the night sky now and then, and keeps every animation in the
// landscape going from one page to the next.
//
// The landscape is permanent, so Turbo carries the same element over, but the browser starts its animations again
// when it's moved. Its clock lives on the element, and on each connect every animation is put back where it was.
const MIN_WAIT = 3 * 60_000, MAX_WAIT = 7 * 60_000
const REACH = 120, FLEE = 70, BACK = 18, FAR = 150, STILL_BEATING = 900
const STAR_MIN = 8_000, STAR_MAX = 25_000

export default class extends Controller {
  static targets = [ "dodge", "bird", "sky" ]
  static values = { first: Number }

  connect() {
    this.clock = this.element.landscapeClock ||= { epoch: Date.now(), due: null, flight: null }
    this.sync()
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) return

    this.offset = { x: 0, y: 0 }
    this.velocity = { x: 0, y: 0 }
    this.fledAt = -Infinity
    this.watch = (event) => this.follow(event)
    document.addEventListener("pointermove", this.watch)

    if (this.clock.flight) this.waitToLand()
    else this.schedule(this.clock.due ? this.clock.due - Date.now() : this.firstValue * 1000 || null)
    this.nextStar()
  }

  disconnect() {
    clearTimeout(this.timer)
    clearTimeout(this.starTimer)
    cancelAnimationFrame(this.frame)
    this.frame = null
    document.removeEventListener("pointermove", this.watch)
  }

  sync() {
    const now = Date.now()
    this.element.getAnimations({ subtree: true }).forEach((animation) => {
      if (!animation.animationName || animation.animationName === "landscape-shooting") return

      const flying = animation.animationName.startsWith("condor-")
      if (flying && !this.clock.flight) return
      animation.currentTime = now - (flying ? this.clock.flight : this.clock.epoch)
    })
  }

  // ---------- the condor's flights

  schedule(wait) {
    wait ??= MIN_WAIT + Math.random() * (MAX_WAIT - MIN_WAIT)
    this.clock.due = Date.now() + wait
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.fly(), Math.max(0, wait))
  }

  fly() {
    this.clock.due = null
    this.clock.flight = Date.now()
    this.waitToLand()
  }

  waitToLand() {
    this.element.classList.add("is-flying")
    this.sync()
    const flight = this.flight("condor-pos", this.birdTarget)
    if (!flight) return this.land()

    flight.finished.then(() => { if (flight.playState === "finished") this.land() }, () => {})
  }

  land() {
    this.clock.flight = null
    this.element.classList.remove("is-flying", "is-fleeing")
    this.settle()
    this.schedule()
  }

  flight(name, element) {
    return element.getAnimations().find((animation) => animation.animationName === name)
  }

  // ---------- out of the pointer's way
  // While the pointer is near, the condor keeps veering off, with some inertia, tilting a little as it climbs or
  // drops, at most 70 px a second and 150 px off its path, beating its wings. Once the pointer is gone it glides again
  // and drifts back.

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
    const want = this.urge(now)
    this.beat(now)
    const ease = 1 - Math.exp(-dt * 2.5)
    this.velocity.x += (want.x - this.velocity.x) * ease
    this.velocity.y += (want.y - this.velocity.y) * ease
    this.offset.x += this.velocity.x * dt
    this.offset.y += this.velocity.y * dt
    const far = Math.hypot(this.offset.x, this.offset.y)
    if (far > FAR) { this.offset.x *= FAR / far; this.offset.y *= FAR / far }

    const still = Math.hypot(this.offset.x, this.offset.y) < 0.3 && Math.hypot(this.velocity.x, this.velocity.y) < 0.3
    const calm = !this.element.classList.contains("is-fleeing")
    if (still && calm && !want.x && !want.y) return this.settle()

    this.place()
    this.frame = requestAnimationFrame((time) => this.step(time))
  }

  urge(now) {
    const box = this.birdTarget.getBoundingClientRect()
    if (box.width && this.pointer) {
      const dx = box.left + box.width / 2 - this.pointer.x, dy = box.top + box.height / 2 - this.pointer.y
      const distance = Math.hypot(dx, dy) || 1
      if (distance < REACH) {
        this.fledAt = now
        const urge = FLEE * Math.sqrt(1 - distance / REACH)
        return { x: (dx / distance) * urge, y: (dy / distance) * urge - urge * 0.2 }
      }
    }
    const away = Math.hypot(this.offset.x, this.offset.y)
    if (!away) return { x: 0, y: 0 }

    const speed = Math.min(BACK, away * 0.5)
    return { x: (-this.offset.x / away) * speed, y: (-this.offset.y / away) * speed }
  }

  // It beats its wings while it flees and for a moment after, and glides again at mid-beat, the moment the beating
  // wings are closest to the gliding ones, in one frame, so the two never show blended.
  beat(now) {
    if (now - this.fledAt < STILL_BEATING) return this.element.classList.add("is-fleeing")
    if (!this.element.classList.contains("is-fleeing")) return

    const beating = this.flight("condor-flap-fw", this.birdTarget.querySelector(".condor-fw2"))
    const phase = beating ? (beating.currentTime / 1000) % 1 : 0.5
    if (Math.abs(phase - 0.5) > 0.04) return

    this.element.classList.add("is-settling")
    this.element.classList.remove("is-fleeing")
    getComputedStyle(this.element).opacity
    requestAnimationFrame(() => requestAnimationFrame(() => this.element.classList.remove("is-settling")))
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
    this.element.classList.remove("is-fleeing")
    this.dodgeTarget.style.transform = ""
  }

  // ---------- shooting stars at night: a streak of light across the top of the sky, every 8 to 25 seconds

  nextStar() {
    clearTimeout(this.starTimer)
    this.starTimer = setTimeout(() => { this.shoot(); this.nextStar() }, STAR_MIN + Math.random() * (STAR_MAX - STAR_MIN))
  }

  shoot() {
    if (this.element.dataset.sky !== "night") return

    const star = document.createElement("i")
    star.className = "landscape-shooting"
    star.style.left = `${10 + Math.random() * 65}%`
    star.style.top = `${2 + Math.random() * 22}%`
    star.style.setProperty("--angle", `${18 + Math.random() * 20}deg`)
    star.addEventListener("animationend", () => star.remove())
    this.skyTarget.append(star)
  }
}
