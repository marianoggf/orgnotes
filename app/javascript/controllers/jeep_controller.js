import { Controller } from "@hotwired/stimulus"

// Natalia's family on the road (decision 87). Every 3 to 7 minutes a winding road draws itself over the near range
// in 3 seconds, the blue Jeep drives along it from left to right in 16, leaning with the slopes, wheels turning and
// body bouncing a little, notes and hearts rising from its windows, and the road fades away in 2.5. "Reducir movimiento"
// keeps the road unbuilt.
//
// The element is permanent, so Turbo carries it from page to page; when the trip started lives on it, and every
// frame is worked out from that, so the trip goes on from where it was.
const MIN_WAIT = 3 * 60_000, MAX_WAIT = 7 * 60_000
const DRAW = 3, DRIVE = 16, FADE = 2.5, SCALE = 1.4, WHEEL = 10, NOTE_EVERY = 350, NOTES = [ "♪", "♫", "♥" ]

export default class extends Controller {
  static targets = [ "layer", "trace", "road", "car", "body", "wheel" ]
  static values = { onItsOwn: Boolean }

  connect() {
    this.trip = this.element.jeepTrip ||= { due: null, started: null }
    if (this.still) return

    if (this.trip.started) this.drive()
    else if (this.onItsOwnValue) this.schedule(this.trip.due && this.trip.due - Date.now())
  }

  disconnect() {
    clearTimeout(this.timer)
    cancelAnimationFrame(this.frame)
  }

  // The button, there only for the trier and only for now, sends it at once; it's the only way his comes.
  send() {
    if (this.still || this.trip.started) return

    clearTimeout(this.timer)
    this.start()
  }

  get still() {
    return matchMedia("(prefers-reduced-motion: reduce)").matches
  }

  schedule(wait) {
    wait ||= MIN_WAIT + Math.random() * (MAX_WAIT - MIN_WAIT)
    this.trip.due = Date.now() + wait
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.start(), Math.max(0, wait))
  }

  start() {
    Object.assign(this.trip, { due: null, started: Date.now() })
    this.drive()
  }

  drive() {
    this.layerTarget.classList.add("is-driving")
    this.length = this.roadTarget.getTotalLength()
    this.traceTarget.style.strokeDasharray = this.length
    this.frame = requestAnimationFrame(() => this.step())
  }

  step() {
    const time = (Date.now() - this.trip.started) / 1000
    if (time > DRAW + DRIVE + FADE) return this.arrive()

    const drawn = Math.min(1, time / DRAW)
    this.traceTarget.style.strokeDashoffset = this.length * (1 - drawn * (2 - drawn))
    this.layerTarget.style.opacity = 1 - Math.max(0, Math.min(1, (time - DRAW - DRIVE) / FADE))
    const driven = (time - DRAW) / DRIVE
    this.place(Math.max(0, Math.min(1, driven)) * this.length, time)
    if (driven > 0 && driven < 1 && Date.now() - (this.noteAt || 0) > NOTE_EVERY) this.sing()
    this.frame = requestAnimationFrame(() => this.step())
  }

  // On the road at that distance, leaning with it, its wheels turned as far as it has rolled.
  place(distance, time) {
    const here = this.roadTarget.getPointAtLength(distance)
    const ahead = this.roadTarget.getPointAtLength(Math.min(this.length, distance + 4))
    const behind = this.roadTarget.getPointAtLength(Math.max(0, distance - 4))
    const lean = Math.atan2(ahead.y - behind.y, ahead.x - behind.x) * 180 / Math.PI
    this.carTarget.setAttribute("transform", `translate(${here.x} ${here.y + 1.5}) rotate(${lean}) scale(${SCALE})`)
    this.bodyTarget.setAttribute("transform", `translate(0 ${Math.sin(time * 13) * 0.25})`)

    const turned = (distance / SCALE / WHEEL) * 180 / Math.PI
    this.wheelTargets.forEach((wheel) => wheel.setAttribute("transform", `rotate(${turned} ${wheel.dataset.x} -10)`))
  }

  // A note or a heart out of a window, rising just over the roof and drifting back a little. It's drawn in the Jeep's
  // own drawing, so it goes along with it instead of being left behind.
  sing() {
    this.noteAt = Date.now()
    const note = document.createElementNS("http://www.w3.org/2000/svg", "text")
    const sign = NOTES[Math.floor(Math.random() * NOTES.length)]
    note.textContent = sign
    note.classList.add("jeep-note")
    note.classList.toggle("is-heart", sign === "♥")
    note.setAttribute("x", -34 + Math.random() * 48)
    note.setAttribute("y", -40)
    note.addEventListener("animationend", () => note.remove())
    this.carTarget.append(note)
  }

  arrive() {
    this.trip.started = null
    this.layerTarget.classList.remove("is-driving")
    this.layerTarget.style.opacity = ""
    if (this.onItsOwnValue) this.schedule()
  }
}
