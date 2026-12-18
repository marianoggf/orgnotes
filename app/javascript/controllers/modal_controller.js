import { Controller } from "@hotwired/stimulus"

// The app's one modal, a native <dialog>: Esc, the focus trap and the inert page come with showModal().
// A click that starts and ends outside the box closes it (a drag that ends outside doesn't). A page opened with one of
// its dialogs' id as the anchor (…#feedback-modal, from the card in Claude's chat) opens with that dialog open. A redraw
// that morphs the page around an open one (the card's menu, at each save) leaves it as it is: open, and with what's
// written in it.
export default class extends Controller {
  static targets = [ "picture" ]

  connect() {
    this.closeAll = () => this.element.querySelectorAll("dialog[open]").forEach(dialog => dialog.close())
    document.addEventListener("turbo:before-cache", this.closeAll)

    // Not on Turbo's preview of a page seen before: the page itself comes right after, and it opens it.
    if (document.documentElement.hasAttribute("data-turbo-preview")) return

    const anchored = location.hash && this.element.querySelector(`dialog[id="${CSS.escape(location.hash.slice(1))}"]`)
    if (anchored) {
      history.replaceState(history.state, "", location.pathname + location.search)
      this.show(anchored)
    }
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

  keep(event) {
    if (event.target === event.currentTarget && event.currentTarget.open) event.preventDefault()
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
