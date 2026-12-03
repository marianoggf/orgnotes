import { Controller } from "@hotwired/stimulus"

// Mauricio's glider (decision 87). Every 30 minutes to 2 hours, at random, it crosses the sky from right to left,
// just above the mountains, in about 20 seconds, sinking a little and rocking gently. The pointer near it is a thermal: warm air
// rises from it, and the glider climbs and slows down, as one circling in a thermal makes little way, for as long as
// the pointer stays near. The higher it is the less a thermal lifts it, and near the top of the window hardly at
// all. Once the pointer leaves, the glider glides on and sinks again. "Reducir movimiento" keeps it on the ground.
//
// The element is permanent, so Turbo carries it from page to page; the flight lives on it and goes on from where it
// was.
const MIN_WAIT = 30 * 60_000, MAX_WAIT = 120 * 60_000
const SPEED = 80, SINK = 6, LIFT = 75, REACH = 180, CEILING = 24, WISP_EVERY = 120

export default class extends Controller {
  static targets = [ "sky", "plane" ]
  static values = { onItsOwn: Boolean }

  connect() {
    this.flight = this.element.gliderFlight ||= { due: null, x: null }
    if (this.still) return

    this.watch = (event) => { this.pointer = { x: event.clientX, y: event.clientY } }
    this.leave = () => { this.pointer = null }
    document.addEventListener("pointermove", this.watch)
    document.documentElement.addEventListener("pointerleave", this.leave)

    if (this.flight.x !== null) this.glide()
    else if (this.onItsOwnValue) this.schedule(this.flight.due && this.flight.due - Date.now())
  }

  disconnect() {
    clearTimeout(this.timer)
    cancelAnimationFrame(this.frame)
    document.removeEventListener("pointermove", this.watch)
    document.documentElement.removeEventListener("pointerleave", this.leave)
  }

  // The button, there only for the trier and only for now, sends it at once; it's the only way his comes.
  send() {
    if (this.still || this.flight.x !== null) return

    clearTimeout(this.timer)
    this.takeOff()
  }

  get still() {
    return matchMedia("(prefers-reduced-motion: reduce)").matches
  }

  schedule(wait) {
    wait ||= MIN_WAIT + Math.random() * (MAX_WAIT - MIN_WAIT)
    this.flight.due = Date.now() + wait
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.takeOff(), Math.max(0, wait))
  }

  // It comes in from the right at a random height between halfway down the window and just over the mountains.
  takeOff() {
    this.skyTarget.classList.add("is-flying")
    const low = innerHeight - 150 - this.planeTarget.getBoundingClientRect().height - 40
    Object.assign(this.flight, {
      due: null, x: innerWidth + 20, y: Math.max(CEILING, low - Math.random() * innerHeight * 0.3), climb: 0, time: 0
    })
    this.glide()
  }

  glide() {
    this.skyTarget.classList.add("is-flying")
    this.last = null
    this.wispAt = 0
    this.frame = requestAnimationFrame(() => this.step())
  }

  step(now = Date.now()) {
    const flight = this.flight, dt = Math.min(0.05, (now - (this.last ?? now)) / 1000)
    this.last = now
    flight.time += dt

    const near = this.near(), lift = near * this.thin(flight.y)
    flight.climb += (LIFT * lift - SINK - flight.climb) * (1 - Math.exp(-dt * 1.4))
    flight.x -= SPEED * (1 - 0.6 * lift) * dt
    flight.y = Math.max(CEILING, flight.y - flight.climb * dt)
    if (near && now - this.wispAt > WISP_EVERY) this.wisp(now)
    if (flight.x < -this.planeTarget.getBoundingClientRect().width - 40) return this.land()

    const rock = Math.sin(flight.time * 0.7) * 1.2
    const pitch = Math.max(-8, Math.min(8, flight.climb * 0.1)) + rock
    this.planeTarget.style.transform =
      `translate(${flight.x}px, ${flight.y + Math.sin(flight.time * 0.5) * 4}px) rotate(${pitch}deg)`
    this.frame = requestAnimationFrame(() => this.step())
  }

  land() {
    this.flight.x = null
    this.skyTarget.classList.remove("is-flying")
    if (this.onItsOwnValue) this.schedule()
  }

  // How near the pointer, the thermal, is: nothing beyond REACH px, up to 1 right on it.
  near() {
    if (!this.pointer) return 0

    const box = this.planeTarget.getBoundingClientRect()
    const distance = Math.hypot(box.left + box.width / 2 - this.pointer.x, box.top + box.height / 2 - this.pointer.y)
    return distance < REACH ? Math.sqrt(1 - distance / REACH) : 0
  }

  // How much a thermal can lift it at that height: fully just over the mountains, less the higher it is, as the
  // square of what's left above it, so that near the top of the window it hardly does.
  thin(y) {
    const ground = innerHeight - 150 - this.planeTarget.getBoundingClientRect().height
    const height = (ground - y) / (ground - CEILING)
    return Math.max(0, Math.min(1, 1 - height)) ** 2
  }

  // A wisp of warm air rising from the pointer, so the thermal shows.
  wisp(now) {
    this.wispAt = now
    const wisp = document.createElement("i")
    wisp.className = "glider-wisp"
    wisp.style.left = `${this.pointer.x + (Math.random() - 0.5) * 50}px`
    wisp.style.top = `${this.pointer.y + Math.random() * 20}px`
    wisp.style.setProperty("--dx", `${(Math.random() - 0.5) * 40}px`)
    wisp.style.setProperty("--t", `${1.4 + Math.random()}s`)
    wisp.addEventListener("animationend", () => wisp.remove())
    this.skyTarget.append(wisp)
  }
}
