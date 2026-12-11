import { Controller } from "@hotwired/stimulus"

// The lines of a list, todo, people, date, link, number or place block. Enter adds the next line, Backspace in an
// empty one removes it, a person's initials follow their name, and a date or a number widens to fit what is in it.
// Their text fields wrap and grow with what is in them (decision 128), and a line break pasted turns into a space.
let added = 0

export default class extends Controller {
  static targets = [ "lines", "template" ]

  connect() {
    this.element.querySelectorAll(".lines").forEach(lines => this.fitFields(lines))
    this.growAll = () => this.element.querySelectorAll(".line textarea").forEach(area => this.grow(area))
    this.growAll()
    window.addEventListener("resize", this.growAll)
  }

  disconnect() {
    window.removeEventListener("resize", this.growAll)
  }

  wrap(event) {
    const area = event.target.closest(".line textarea")
    if (!area) return
    if (/[\r\n]/.test(area.value)) area.value = area.value.replace(/\s*[\r\n]+\s*/g, " ")
    this.grow(area)
  }

  grow(area) {
    area.style.height = "auto"
    area.style.height = `${area.scrollHeight}px`
  }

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

  fit(event) {
    if (event.target.matches(".line-when, .line-num")) this.fitFields(event.target.closest(".lines"))
  }

  // Every date or number of a block takes the width of the widest, so what follows them stays in one column.
  fitFields(lines) {
    const fields = [ ...lines.querySelectorAll(".line-when, .line-num") ]
    fields.forEach(field => field.style.width = "")
    const widest = Math.max(0, ...fields.map(field => field.scrollWidth - field.clientWidth))
    if (widest > 0) fields.forEach(field => field.style.width = `${field.clientWidth + widest + 4}px`)
  }

  firstField(line) {
    return line.querySelector("input:not([type=checkbox]):not([type=hidden]), textarea")
  }

  changed() {
    this.element.dispatchEvent(new Event("input", { bubbles: true }))
  }
}
