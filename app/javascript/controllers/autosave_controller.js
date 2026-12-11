import { Controller } from "@hotwired/stimulus"
import LiveController from "controllers/live_controller"

// Saves a draft's form in the background: a moment after the last change, or right away for files. A draft lives
// in the database, so what's on screen is what the assistant reads and what "Guardar y ver completo" saves.
const forms = new Set()

export default class extends Controller {
  // Sends every change still waiting, and waits for all of them (before saving the topic, or asking the assistant).
  static flushAll() {
    return Promise.all([ ...forms ].map(form => form.saveNow()))
  }

  connect() {
    this.queue = Promise.resolve()
    forms.add(this)
  }

  disconnect() {
    forms.delete(this)
    this.saveNow()
  }

  save(event) {
    if (event?.target?.type === "file") return
    this.dirty = true
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.saveNow(), 500)
  }

  submit(event) {
    event.preventDefault()
    this.save()
    this.saveNow()
  }

  saveNow() {
    clearTimeout(this.timer)
    if (!this.dirty) return this.queue
    this.dirty = false
    const body = new FormData(this.element)
    for (const [ key, value ] of [ ...body ]) if (value instanceof File) body.delete(key)
    return this.send(body)
  }

  // Uploads the files just picked or dropped, with the rest of the form. The block comes back redrawn with them.
  upload() {
    clearTimeout(this.timer)
    this.dirty = false
    return this.send(new FormData(this.element))
  }

  send(body) {
    const headers = { "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content, "X-Card-Tab": LiveController.tab, Accept: "text/vnd.turbo-stream.html" }
    this.queue = this.queue
      .then(() => fetch(this.element.action, { method: "POST", body, headers }))
      .then(async response => {
        if (response.headers.get("Content-Type")?.includes("turbo-stream")) window.Turbo.renderStreamMessage(await response.text())
      })
      .catch(error => console.error(error))
    return this.queue
  }
}
