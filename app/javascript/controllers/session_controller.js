import { Controller } from "@hotwired/stimulus"

// Twenty minutes without use close the session on the server (decision 70). With a minute to go, the page asks the
// server how much is left, since a save in the background may have used the session meanwhile, and warns when it's
// the last minute. Closing the warning, by its button or any other way, is use. Once it's over, the page is opened
// again: the server sends it to the sign-in, saying why, and back here after.
export default class extends Controller {
  static values = { url: String, secondsLeft: Number }
  static WARNING = 60

  connect() {
    this.dialog = this.element.querySelector("dialog")
    this.closed = () => { if (this.quiet) this.quiet = false; else this.stay() }
    this.dialog.addEventListener("close", this.closed)
    this.shown = () => { if (document.visibilityState === "visible") this.check() }
    document.addEventListener("visibilitychange", this.shown)
    this.wait(this.secondsLeftValue - this.constructor.WARNING)
  }

  disconnect() {
    clearTimeout(this.timer)
    this.dialog.removeEventListener("close", this.closed)
    document.removeEventListener("visibilitychange", this.shown)
  }

  async check() {
    const left = await this.secondsLeft()
    if (left === null) return this.wait(30)
    if (left === 0) return this.expire()
    if (left > this.constructor.WARNING) {
      this.wait(left - this.constructor.WARNING)
      if (this.dialog.open) this.closeQuietly()
    } else {
      this.wait(left)
      if (!this.dialog.open) this.dialog.showModal()
    }
  }

  async stay() {
    if (this.leaving) return
    try {
      await fetch(this.urlValue, { method: "PATCH", headers: { "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content } })
    } catch (error) {
      console.error(error)
    }
    this.check()
  }

  expire() {
    clearTimeout(this.timer)
    this.leaving = true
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

  // Closes the warning without it counting as use. The dialog says it closed a moment later, in its close event.
  closeQuietly() {
    this.quiet = true
    this.dialog.close()
  }
}
