import { Controller } from "@hotwired/stimulus"

// Twenty minutes without use lock the session on the server (decisions 70 and 77). When they should be up, the page
// asks the server how much is left, since a save in the background or another tab may have used the session
// meanwhile, and once it's locked the page opens itself again: the server sends it to the PIN, and back here after,
// so what was on the screen doesn't stay there. A computer that slept checks as soon as the page is seen again.
export default class extends Controller {
  static values = { url: String, secondsLeft: Number }

  connect() {
    this.shown = () => { if (document.visibilityState === "visible") this.check() }
    document.addEventListener("visibilitychange", this.shown)
    this.wait(this.secondsLeftValue)
  }

  disconnect() {
    clearTimeout(this.timer)
    document.removeEventListener("visibilitychange", this.shown)
  }

  async check() {
    const left = await this.secondsLeft()
    if (left === null) return this.wait(30)
    if (left === 0) return this.lock()
    this.wait(left)
  }

  lock() {
    clearTimeout(this.timer)
    window.Turbo.visit(window.location.href, { action: "replace" })
  }

  async secondsLeft() {
    try {
      const response = await fetch(this.urlValue, { headers: { Accept: "application/json" } })
      return response.ok ? (await response.json()).seconds_left : null
    } catch (error) {
      console.error(error)
      return null
    }
  }

  wait(seconds) {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.check(), Math.max(seconds, 0) * 1000)
  }
}
