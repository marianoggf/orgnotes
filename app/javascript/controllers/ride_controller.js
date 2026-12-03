import { Controller } from "@hotwired/stimulus"

// A car crossing the landscape for one user (decision 87): Natalia's family in their Jeep, Cristina in her Strada.
// Every 30 minutes to 2 hours, at random, it drives along its track from left to right in `drive` seconds, leaning
// with the slopes, wheels turning and body bouncing a little, notes (and hearts, for the family) rising from its
// windows. A road
// first draws itself in `draw` seconds and fades away in `fade` after (the Jeep's); with none, the car rides the
// mountains' own edge, raising dust (the Strada's). "Reducir movimiento" keeps it home.
//
// The element is permanent, so Turbo carries it from page to page; when the trip started lives on it, and every
// frame is worked out from that, so the trip goes on from where it was.
const MIN_WAIT = 30 * 60_000, MAX_WAIT = 120 * 60_000
const WHEEL = 10, NOTE_EVERY = 350, DUST_EVERY = 90

export default class extends Controller {
  static targets = [ "layer", "trace", "road", "car", "body", "wheel" ]
  static values = {
    onItsOwn: Boolean, draw: Number, drive: Number, fade: Number, scale: Number, signs: Array, notes: Array,
    dust: Boolean
  }

  connect() {
    this.trip = this.element.rideTrip ||= { due: null, started: null }
    if (this.still) return

    if (this.trip.started) this.ride()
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
    this.ride()
  }

  ride() {
    this.layerTarget.classList.add("is-driving")
    this.length = this.roadTarget.getTotalLength()
    if (this.hasTraceTarget) this.traceTarget.style.strokeDasharray = this.length
    this.frame = requestAnimationFrame(() => this.step())
  }

  step() {
    const time = (Date.now() - this.trip.started) / 1000
    if (time > this.drawValue + this.driveValue + this.fadeValue) return this.arrive()

    if (this.hasTraceTarget) {
      const drawn = Math.min(1, time / this.drawValue)
      this.traceTarget.style.strokeDashoffset = this.length * (1 - drawn * (2 - drawn))
    }
    if (this.fadeValue) {
      this.layerTarget.style.opacity = 1 - Math.max(0, Math.min(1, (time - this.drawValue - this.driveValue) / this.fadeValue))
    }
    const driven = (time - this.drawValue) / this.driveValue, moving = driven > 0 && driven < 1
    this.place(Math.max(0, Math.min(1, driven)) * this.length, time)
    if (moving && Date.now() - (this.noteAt || 0) > NOTE_EVERY) this.sing()
    if (moving && this.dustValue && Date.now() - (this.dustAt || 0) > DUST_EVERY) this.dust(driven * this.length)
    this.frame = requestAnimationFrame(() => this.step())
  }

  // On its track at that distance, leaning with it, its wheels turned as far as it has rolled.
  place(distance, time) {
    const here = this.roadTarget.getPointAtLength(distance)
    const ahead = this.roadTarget.getPointAtLength(Math.min(this.length, distance + 4))
    const behind = this.roadTarget.getPointAtLength(Math.max(0, distance - 4))
    const lean = Math.atan2(ahead.y - behind.y, ahead.x - behind.x) * 180 / Math.PI
    this.carTarget.setAttribute("transform", `translate(${here.x} ${here.y + 1.5}) rotate(${lean}) scale(${this.scaleValue})`)
    this.bodyTarget.setAttribute("transform", `translate(0 ${Math.sin(time * 13) * 0.25})`)

    const turned = (distance / this.scaleValue / WHEEL) * 180 / Math.PI
    this.wheelTargets.forEach((wheel) => wheel.setAttribute("transform", `rotate(${turned} ${wheel.dataset.x} -10)`))
  }

  // A note (or a heart) out of a window, rising just over the roof and drifting back a little. It's drawn in the
  // car's own drawing, so it goes along with it instead of being left behind.
  sing() {
    this.noteAt = Date.now()
    const [ from, across ] = this.notesValue
    const note = document.createElementNS("http://www.w3.org/2000/svg", "text")
    const sign = this.signsValue[Math.floor(Math.random() * this.signsValue.length)]
    note.textContent = sign
    note.classList.add("ride-note")
    note.classList.toggle("is-heart", sign === "♥")
    note.setAttribute("x", from + Math.random() * across)
    note.setAttribute("y", -40)
    note.addEventListener("animationend", () => note.remove())
    this.carTarget.append(note)
  }

  // A puff of dust where the back wheel touches the mountain, left behind as the car drives on.
  dust(distance) {
    this.dustAt = Date.now()
    const ground = this.roadTarget.getPointAtLength(Math.max(0, distance - 30 * this.scaleValue))
    const puff = document.createElementNS("http://www.w3.org/2000/svg", "circle")
    puff.classList.add("ride-dust")
    puff.setAttribute("cx", ground.x + (Math.random() - 0.5) * 6)
    puff.setAttribute("cy", ground.y - 1)
    puff.setAttribute("r", 2.5 + Math.random() * 2)
    puff.addEventListener("animationend", () => puff.remove())
    this.layerTarget.insertBefore(puff, this.carTarget)
  }

  arrive() {
    this.trip.started = null
    this.layerTarget.classList.remove("is-driving")
    this.layerTarget.style.opacity = ""
    if (this.onItsOwnValue) this.schedule()
  }
}
