import { Controller } from "@hotwired/stimulus"

// The box over the list of cards a share can go to (decision 134): as it's typed, only the cards whose title or kind
// has every word stay, whatever their accents or capitals, a company with none left goes with them, and a line says
// so when no card is left at all.
export default class extends Controller {
  static targets = [ "input", "item", "group", "none" ]

  narrow() {
    const words = this.plain(this.inputTarget.value).split(/\s+/).filter(Boolean)
    this.itemTargets.forEach(item => {
      const text = this.plain(item.dataset.filterText)
      item.hidden = !words.every(word => text.includes(word))
    })
    this.groupTargets.forEach(group => {
      group.hidden = !this.itemTargets.some(item => group.contains(item) && !item.hidden)
    })
    this.noneTarget.hidden = this.itemTargets.some(item => !item.hidden)
  }

  plain(text) {
    return (text || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
  }
}
