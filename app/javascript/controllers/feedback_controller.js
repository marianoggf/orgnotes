import { Controller } from "@hotwired/stimulus"

// The thumbs under the card's field. Pressing one opens the card to say more, with that thumb's question as the
// placeholder, and sets the vote the form sends; pressing it again, Cancelar or Esc closes it. The text grows as it's typed, up to the CSS's
// max-height, then scrolls.
export default class extends Controller {
  static targets = [ "up", "down", "vote", "card", "text" ]
  static values = { up: String, down: String }

  vote({ params: { vote } }) {
    const button = vote === "up" ? this.upTarget : this.downTarget
    if (button.getAttribute("aria-pressed") === "true") return this.cancel()

    this.upTarget.setAttribute("aria-pressed", vote === "up")
    this.downTarget.setAttribute("aria-pressed", vote === "down")
    this.voteTarget.value = vote
    this.textTarget.placeholder = vote === "up" ? this.upValue : this.downValue
    this.cardTarget.hidden = false
    this.textTarget.focus()
    this.grow()
  }

  grow() {
    this.textTarget.style.height = "auto"
    this.textTarget.style.height = `${this.textTarget.scrollHeight}px`
  }

  cancel() {
    this.upTarget.setAttribute("aria-pressed", false)
    this.downTarget.setAttribute("aria-pressed", false)
    this.voteTarget.value = ""
    this.cardTarget.hidden = true
    this.textTarget.value = ""
    this.textTarget.style.height = ""
  }
}
