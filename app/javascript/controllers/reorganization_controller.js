import { Controller } from "@hotwired/stimulus"

// The changes of a reorganization's proposal (MAR-7), each on Sí or No: Sí keeps its box ticked in the form that
// applies them, No unticks it and fades the change. The foot says how many are on Sí, and so does the apply button,
// which waits while none is. A list the assistant draws again starts all on Sí.
export default class extends Controller {
  static targets = [ "change", "box", "count", "apply" ]
  static values = { count: String, applyOne: String, applyOther: String, applyNone: String }

  changeTargetConnected() {
    this.refresh()
  }

  changeTargetDisconnected() {
    this.refresh()
  }

  accept(event) {
    this.pick(event, true)
  }

  reject(event) {
    this.pick(event, false)
  }

  pick(event, on) {
    const change = event.currentTarget.closest("[data-reorganization-target~=change]")
    change.querySelector("input[type=checkbox]").checked = on
    change.classList.toggle("off", !on)
    const [ yes, no ] = change.querySelectorAll(".change-toggle button")
    yes.setAttribute("aria-pressed", on)
    no.setAttribute("aria-pressed", !on)
    this.refresh()
  }

  refresh() {
    if (!this.hasApplyTarget) return
    const total = this.boxTargets.length
    const on = this.boxTargets.filter(box => box.checked).length
    this.countTarget.textContent = total ? this.countValue.replace("%{on}", on).replace("%{total}", total) : ""
    this.applyTarget.textContent = on === 0 ? this.applyNoneValue : (on === 1 ? this.applyOneValue : this.applyOtherValue.replace("%{count}", on))
    this.applyTarget.disabled = on === 0
  }
}
