import { Controller } from "@hotwired/stimulus"
import AutosaveController from "controllers/autosave_controller"

// The card saves itself: every 10 seconds while its form is open, when the page is hidden, and before leaving by
// the way back, the draft goes into the card (as a new version, when something changed) and the history in the top
// row is redrawn. An edit not saved yet can already be undone, and the version undone can no longer be redone,
// since the next save drops it.
export default class extends Controller {
  static targets = [ "history", "undo", "redo" ]
  static values = { url: String }
  static EVERY = 10_000

  connect() {
    this.timer = setInterval(() => this.save(), this.constructor.EVERY)
    this.hidden = () => { if (document.visibilityState === "hidden") this.save({ keepalive: true }) }
    document.addEventListener("visibilitychange", this.hidden)
  }

  disconnect() {
    clearInterval(this.timer)
    document.removeEventListener("visibilitychange", this.hidden)
  }

  async save({ keepalive = false } = {}) {
    try {
      await AutosaveController.flushAll()
      const response = await fetch(this.urlValue, {
        method: "POST", keepalive,
        headers: { "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content, Accept: "text/vnd.turbo-stream.html" }
      })
      if (response.ok && response.headers.get("Content-Type")?.includes("turbo-stream")) window.Turbo.renderStreamMessage(await response.text())
    } catch (error) {
      console.error(error)
    }
  }

  async leave(event) {
    event.preventDefault()
    const url = event.currentTarget.href
    await this.save()
    window.Turbo.visit(url)
  }

  edited(event) {
    if (event.target.closest(".instruction") || !this.hasHistoryTarget || this.historyTarget.dataset.saved === "0") return
    this.undoTarget.disabled = false
    this.redoTarget.disabled = true
  }
}
