import { Controller } from "@hotwired/stimulus"

// Pictures and PDFs for the assistant, attached in the field under the card form's card (decision 85). Files dragged
// anywhere on the page open the field into a drop zone over the blurred page, and drop anywhere; the clip in the
// field picks them, and pasting into the field adds them too. Each waits as a thumbnail over the text, with its × to
// take it away, and goes with the next instruction (the hidden files[] input the form sends). What isn't a picture
// or a PDF, or is too big for the assistant to read, stays out and the bar says why. Once the assistant answers the
// instruction, they go with the text (instruction:cleared). Files the widget offered along with the card come already
// waiting, each with its hidden file_ids[] (data-offered), and go or stay the same way.
export default class extends Controller {
  static targets = [ "input", "list", "template" ]
  static values = { limits: Object, images: Array, wrongKind: String, tooBig: String, remove: String }

  connect() {
    this.files = []
    this.depth = 0
  }

  disconnect() {
    this.clear()
  }

  pick() {
    if (!this.busy) this.inputTarget.click()
  }

  // The picker gave files: they join the ones waiting (the input only ever holds what's waiting).
  picked() {
    const files = [ ...this.inputTarget.files ]
    this.sync()
    this.add(files)
  }

  paste(event) {
    const files = [ ...(event.clipboardData?.files || []) ]
    if (!files.length || this.busy) return
    event.preventDefault()
    this.add(files)
  }

  // A drag of files over the page: the field opens, and the page under it blurs, until they're dropped or taken away.
  enter(event) {
    if (!this.carriesFiles(event)) return
    this.depth++
    this.dragging(true)
  }

  over(event) {
    if (!this.carriesFiles(event)) return
    event.preventDefault()
    event.dataTransfer.dropEffect = this.busy ? "none" : "copy"
    this.field.classList.toggle("attach-over", !!event.target.closest?.(".ai-field"))
  }

  leave(event) {
    if (!this.carriesFiles(event)) return
    this.depth = Math.max(0, this.depth - 1)
    if (!this.depth) this.dragging(false)
  }

  drop(event) {
    if (!this.carriesFiles(event)) return
    event.preventDefault()
    this.depth = 0
    this.dragging(false)
    if (!this.busy) this.add([ ...event.dataTransfer.files ])
  }

  remove(event) {
    const item = event.target.closest(".attach-item")
    if (item.hasAttribute("data-offered")) item.querySelector("input")?.remove()
    else this.files.splice([ ...this.listTarget.querySelectorAll(".attach-item:not([data-offered])") ].indexOf(item), 1)
    URL.revokeObjectURL(item.querySelector("img")?.src)
    item.classList.add("leaving")
    item.addEventListener("animationend", () => item.remove(), { once: true })
    this.sync()
  }

  // Sent and answered: what was attached went with the instruction.
  clear() {
    this.files = []
    this.listTarget.querySelectorAll("img").forEach(image => URL.revokeObjectURL(image.src))
    this.listTarget.replaceChildren()
    this.sync()
  }

  add(files) {
    const refused = []
    for (const file of files) {
      const kind = this.imagesValue.includes(file.type) ? "image" : file.type === "application/pdf" ? "document" : null
      if (!kind) refused.push(this.wrongKindValue.replace("%{name}", file.name))
      else if (file.size > this.limitsValue[kind]) refused.push(this.tooBigValue.replace("%{name}", file.name).replace("%{limit}", `${this.limitsValue[kind] / 1024 / 1024} MB`))
      else {
        this.files.push(file)
        this.listTarget.append(this.thumbnail(file, kind))
      }
    }
    this.sync()
    if (refused.length) this.refuse(refused.join(". "))
  }

  thumbnail(file, kind) {
    const item = this.templateTarget.content.firstElementChild.cloneNode(true)
    item.dataset.kind = kind
    item.title = file.name
    item.querySelector(".attach-name").textContent = file.name
    const remove = item.querySelector(".attach-x")
    remove.title = this.removeValue.replace("%{name}", file.name)
    remove.setAttribute("aria-label", remove.title)
    if (kind === "image") {
      const image = document.createElement("img")
      image.alt = ""
      image.src = URL.createObjectURL(file)
      item.querySelector(".attach-thumb").replaceChildren(image)
    }
    return item
  }

  // The hidden input holds exactly the files waiting, so the form sends them.
  sync() {
    const transfer = new DataTransfer()
    this.files.forEach(file => transfer.items.add(file))
    this.inputTarget.files = transfer.files
    this.field.classList.toggle("attach-has", this.files.length > 0 || this.listTarget.querySelector(".attach-item input") !== null)
  }

  // What stayed out, in the bar under the field, as the assistant's own failures show; the field shakes.
  refuse(text) {
    const bar = document.getElementById("instruction_bar")
    if (bar && !this.busy) {
      bar.dataset.state = "failed"
      bar.replaceChildren(Object.assign(document.createElement("span"), { className: "instruction-say" }))
      bar.firstChild.append(Object.assign(document.createElement("em"), { textContent: text }))
    }
    this.field.classList.remove("attach-refused")
    void this.field.offsetWidth
    this.field.classList.add("attach-refused")
  }

  dragging(on) {
    this.element.classList.toggle("attach-dragging", on && !this.busy)
    if (!on) this.field.classList.remove("attach-over")
  }

  carriesFiles(event) {
    return [ ...(event.dataTransfer?.types || []) ].includes("Files")
  }

  // While the assistant works, nothing more is taken.
  get busy() {
    return this.field.classList.contains("working")
  }

  get field() {
    return this.element.querySelector(".instruction .ai-field")
  }
}
