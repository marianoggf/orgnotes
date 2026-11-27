import { Controller } from "@hotwired/stimulus"
import AutosaveController from "controllers/autosave_controller"

// "Guardar tarjeta" (the floppy disk): everything still being saved goes first, then the topic is saved.
export default class extends Controller {
  async save(event) {
    if (this.flushed) return
    event.preventDefault()
    const button = event.currentTarget
    await AutosaveController.flushAll()
    this.flushed = true
    button.click()
  }
}
