import { Controller } from "@hotwired/stimulus"

// Picking files with a button, or dropping them on the element. The file input does the rest: its form
// is submitted (a logo, a cover), or it tells the block it changed (autosave uploads it).
export default class extends Controller {
  static targets = [ "input", "zone" ]
  static classes = [ "over" ]

  pick() {
    this.inputTarget.click()
  }

  submit() {
    this.element.requestSubmit()
  }

  over(event) {
    if (!event.dataTransfer.types.includes("Files")) return
    event.preventDefault()
    this.zone.classList.add(this.overClass)
  }

  leave(event) {
    if (!this.element.contains(event.relatedTarget)) this.zone.classList.remove(this.overClass)
  }

  drop(event) {
    if (!event.dataTransfer.files.length) return
    event.preventDefault()
    this.zone.classList.remove(this.overClass)
    this.inputTarget.files = event.dataTransfer.files
    this.inputTarget.dispatchEvent(new Event("change", { bubbles: true }))
  }

  get zone() {
    return this.hasZoneTarget ? this.zoneTarget : this.element
  }
}
