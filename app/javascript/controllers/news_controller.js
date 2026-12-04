import { Controller } from "@hotwired/stimulus"

// The bell beside the avatar (decision 116). Its list loads the first time it opens; once it's shown, the news in it
// are read: the dot goes, and the next page marks nothing of it as new.
export default class extends Controller {
  static targets = [ "dot" ]
  static values = { url: String }

  read() {
    if (!this.hasDotTarget) return

    this.dotTarget.remove()
    fetch(this.urlValue, { method: "PATCH", headers: { "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content } })
  }
}
