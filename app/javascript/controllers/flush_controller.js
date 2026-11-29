import { Controller } from "@hotwired/stimulus"
import AutosaveController from "controllers/autosave_controller"

// A button that goes only once everything still being saved on the form has been: "Guardar y ver completo", the floppy disk, undo and redo.
export default class extends Controller {
  async go(event) {
    if (this.flushed) {
      this.flushed = false
      return
    }
    event.preventDefault()
    const button = event.currentTarget
    await AutosaveController.flushAll()
    this.flushed = true
    button.click()
  }
}
