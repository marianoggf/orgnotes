import { Controller } from "@hotwired/stimulus"

// The notice of the cards' videos, at the foot of every page (decision 94). Its links go to the card with the video's
// modal open (…#animation-modal, the modal controller). On that card's own page there's nowhere to go: the modal opens.
export default class extends Controller {
  open(event) {
    const modal = document.getElementById("animation-modal")
    if (!modal || new URL(event.currentTarget.href).pathname !== location.pathname) return

    event.preventDefault()
    if (!modal.open) modal.showModal()
  }
}
