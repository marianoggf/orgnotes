import { Controller } from "@hotwired/stimulus"

// The PIN's four boxes (decision 77): a real field lies over them, unseen, and each number typed puts a dot in the
// next box. Only numbers go in. A step's button waits for its four. The first time there are two steps, the PIN and
// the PIN again: Seguir, or Enter, goes from one to the other, unless the PIN is one of the easy ones the server would
// refuse: then the first step says so and empties.
export default class extends Controller {
  static targets = ["input", "step", "alert"]
  static values = { easy: Array, easyMessage: String }

  connect() {
    this.inputTargets.forEach((input) => this.render(input))
  }

  type({ target }) {
    target.value = target.value.replace(/\D/g, "").slice(0, 4)
    this.render(target)
  }

  draw({ target }) {
    this.render(target)
  }

  next(event) {
    event.preventDefault()
    const [first, second] = this.stepTargets
    const pin = this.inputTargets[0]
    if (!second || pin.value.length < 4) return
    if (this.easyValue.includes(pin.value)) {
      this.alertTarget.textContent = this.easyMessageValue
      this.alertTarget.hidden = false
      pin.value = ""
      return this.render(pin)
    }

    first.hidden = true
    second.hidden = false
    second.querySelector("input").focus()
  }

  render(input) {
    const length = input.value.length
    const focused = document.activeElement === input
    input.closest(".pin-field").querySelectorAll(".pin-boxes i").forEach((box, index) => {
      box.classList.toggle("on", index < length)
      box.classList.toggle("cur", focused && index === Math.min(length, 3))
    })
    const button = input.closest(".pin-step")?.querySelector(".pin-go")
    if (button) button.disabled = length < 4
  }
}
