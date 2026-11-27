import { Controller } from "@hotwired/stimulus"

// The model's slider (decision 34): clicking a name checks its radio; dragging moves the knob along the track and,
// let go, snaps it to the nearest notch. Either way the form is sent as soon as the pick changes.
export default class extends Controller {
  static targets = [ "track", "knob", "radio" ]

  connect() {
    this.place()
  }

  pick() {
    this.place()
    this.element.requestSubmit()
  }

  grab(event) {
    if (event.button !== 0) return
    this.start = event.clientX
    this.dragged = false
  }

  drag(event) {
    if (this.start === undefined) return
    if (!this.dragged) {
      if (Math.abs(event.clientX - this.start) < 4) return
      this.dragged = true
      this.element.setPointerCapture(event.pointerId)
      this.element.classList.add("dragging")
    }
    this.knobTarget.style.setProperty("--at", this.fraction(event.clientX))
  }

  drop(event) {
    if (this.start === undefined) return
    this.start = undefined
    if (!this.dragged) return

    this.element.classList.remove("dragging")
    const radio = this.radioTargets[Math.round(this.fraction(event.clientX) * (this.radioTargets.length - 1))]
    if (radio.checked) {
      this.place()
    } else {
      radio.checked = true
      this.pick()
    }
  }

  // The click that ends a drag isn't a click on a name.
  click(event) {
    if (!this.dragged) return
    event.preventDefault()
    this.dragged = false
  }

  place() {
    const at = this.radioTargets.findIndex((radio) => radio.checked)
    this.knobTarget.style.setProperty("--at", at / (this.radioTargets.length - 1))
  }

  fraction(x) {
    const track = this.trackTarget.getBoundingClientRect()
    return Math.min(1, Math.max(0, (x - track.left) / track.width))
  }
}
