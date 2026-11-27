import { Controller } from "@hotwired/stimulus"

// The lines of a list, todo, people, date, link, number or place block. Enter adds the next line, Backspace in an
// empty one removes it, and a person's initials follow their name.
let added = 0

export default class extends Controller {
  static targets = [ "lines", "template" ]

  key(event) {
    const line = event.target.closest(".line")
    if (!line || event.target.type === "checkbox") return

    if (event.key === "Enter") {
      event.preventDefault()
      line.insertAdjacentHTML("afterend", this.templateTarget.innerHTML.replaceAll("INDEX", `${Date.now()}${added++}`))
      this.firstField(line.nextElementSibling).focus()
      this.changed()
    }
    const first = this.firstField(line)
    if (event.key === "Backspace" && event.target === first && !first.value && this.linesTarget.children.length > 1) {
      event.preventDefault()
      const next = line.previousElementSibling || line.nextElementSibling
      line.remove()
      this.firstField(next).focus()
      this.changed()
    }
  }

  initials(event) {
    const avatar = event.target.closest(".line")?.querySelector(".line-av")
    if (avatar && event.target === avatar.nextElementSibling) {
      avatar.textContent = event.target.value.replace(/&/g, "").split(/\s+/).filter(Boolean).slice(0, 2).map(word => word[0]).join("").toUpperCase()
    }
  }

  firstField(line) {
    return line.querySelector("input:not([type=checkbox]):not([type=hidden])")
  }

  changed() {
    this.element.dispatchEvent(new Event("input", { bubbles: true }))
  }
}
