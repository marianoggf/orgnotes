import { Controller } from "@hotwired/stimulus"

// When the hunter shoots the condor down on the home page, the sun says it in a bubble under it, for a few seconds,
// instead of the landscape's toast (decision 109).
const FOR = 4000

export default class extends Controller {
  say(event) {
    event.preventDefault()
    const head = this.element.parentElement.getBoundingClientRect()
    const sun = this.element.parentElement.querySelector(".cordillera-sun").getBoundingClientRect()
    this.element.style.top = `${sun.bottom + 14 - head.top}px`
    this.element.style.right = `${head.right - sun.left - sun.width / 2 - 96}px`
    this.element.classList.add("is-on")
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.element.classList.remove("is-on"), FOR)
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}
