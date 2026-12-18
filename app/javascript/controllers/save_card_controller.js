import { Controller } from "@hotwired/stimulus"
import AutosaveController from "controllers/autosave_controller"
import LiveController from "controllers/live_controller"

// The card saves itself: every 10 seconds while its form is open, when the page is hidden, and before leaving by
// the way back, the draft goes into the card (as a new version) and the history in the top row is redrawn. Only
// when something was changed by hand since the last save: typed, a part added, removed or moved. What the assistant
// writes is saved by the server, and undo and redo save themselves. An edit not saved yet can already be undone,
// and the version undone can no longer be redone, since the next save drops it. What's typed in a modal (asking for
// the card's video, a note to Mariano) isn't the card's.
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
    if (!this.changed) return
    this.changed = false
    try {
      await AutosaveController.flushAll()
      const response = await fetch(this.urlValue, {
        method: "POST", keepalive,
        headers: { "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content, "X-Card-Tab": LiveController.tab, Accept: "text/vnd.turbo-stream.html" }
      })
      if (!response.ok) this.changed = true
      if (response.ok && response.headers.get("Content-Type")?.includes("turbo-stream")) window.Turbo.renderStreamMessage(await response.text())
    } catch (error) {
      this.changed = true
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
    if (event.target.closest(".instruction, .history, .feedback, dialog")) return
    this.changed = true
    if (!this.hasHistoryTarget || this.historyTarget.dataset.saved === "0") return
    this.undoTarget.disabled = false
    this.redoTarget.disabled = true
  }
}
