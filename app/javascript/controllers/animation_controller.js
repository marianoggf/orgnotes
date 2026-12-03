import { Controller } from "@hotwired/stimulus"

// A card's video while it's made (decision 88). The news that it's ready, or that it failed, comes by itself; in case
// it doesn't (the connection dropped, or what made the video died), the modal asks how it's going every so often,
// and once more when the video's time is up, which is when the app gives up on it. So it never waits for ever.
const EVERY = 20

export default class extends Controller {
  static values = { url: String, left: Number }

  connect() {
    this.until = Date.now() + this.leftValue * 1000
    this.wait()
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  // Asks again in a while, or just after the time is up if that comes first.
  wait() {
    const left = (this.until - Date.now()) / 1000 + 2
    this.timer = setTimeout(() => this.ask(), Math.max(2, Math.min(EVERY, left)) * 1000)
  }

  // The answer is the modal as it is now, or nothing while the video is still being made.
  async ask() {
    try {
      const response = await fetch(this.urlValue, { headers: { Accept: "text/vnd.turbo-stream.html" } })
      if (response.ok && response.headers.get("Content-Type")?.includes("turbo-stream")) return window.Turbo.renderStreamMessage(await response.text())
    } catch {
      // No connection now: it's asked again.
    }
    if (this.element.isConnected) this.wait()
  }
}
