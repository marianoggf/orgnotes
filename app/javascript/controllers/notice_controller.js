import { Controller } from "@hotwired/stimulus"

// The notice of the cards' videos, at the foot of every page (decision 94). Its links go to the card with the video's
// modal open (…#animation-modal, the modal controller). On that card's own form there's nowhere to go: the modal opens.
// The form is at its draft's address, so it says which card it is (data-card-path).
export default class extends Controller {
  open(event) {
    const modal = document.getElementById("animation-modal")
    const here = document.querySelector("[data-card-path]")?.dataset.cardPath
    if (!modal || new URL(event.currentTarget.href).pathname !== here) return

    event.preventDefault()
    if (!modal.open) modal.showModal()
  }
}
