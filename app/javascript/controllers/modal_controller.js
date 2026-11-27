import { Controller } from "@hotwired/stimulus"

// The app's one modal, a native <dialog>: Esc, the focus trap and the inert page come with showModal().
// A click that starts and ends outside the box closes it (a drag that ends outside doesn't).
export default class extends Controller {
  static targets = [ "picture" ]

  connect() {
    this.closeAll = () => this.element.querySelectorAll("dialog[open]").forEach(dialog => dialog.close())
    document.addEventListener("turbo:before-cache", this.closeAll)
  }

  disconnect() {
    document.removeEventListener("turbo:before-cache", this.closeAll)
  }

  open({ params: { id } }) {
    this.show(document.getElementById(id))
  }

  close(event) {
    event.target.closest("dialog").close()
  }

  press(event) {
    this.pressedOutside = event.target === event.currentTarget
  }

  clickOutside(event) {
    if (event.target === event.currentTarget && this.pressedOutside) event.currentTarget.close()
  }

  // A picture, big, with its caption as the title.
  picture({ params: { url, caption } }) {
    const dialog = this.pictureTarget.closest("dialog")
    this.pictureTarget.src = url
    this.pictureTarget.alt = caption
    dialog.querySelector(".modal-title").textContent = caption
    this.show(dialog)
  }

  show(dialog) {
    dialog.showModal()
    if (!dialog.querySelector("[autofocus]")) dialog.focus()
  }
}
