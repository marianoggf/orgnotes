import { Controller } from "@hotwired/stimulus"
import AutosaveController from "controllers/autosave_controller"

// Instructions for the assistant from the field under the card form's card. What you write is sent (after anything
// still being saved) and the bar under the field takes over: the server replaces it with the step it's on, then
// with its answer and Descartar. Meanwhile what it changes on the card arrives over the page's Turbo Stream and is
// typed out, fast. The answer leaves after a few seconds, or as soon as you edit the card. A question comes in the
// bubble over the card instead, and the field says to answer it there. From the moment it's sent until the assistant
// ends without a question, the card and the parts to add are locked: only the field takes the answer.
export default class extends Controller {
  static targets = [ "card", "form", "input", "file", "bar", "question" ]
  static values = { placeholder: String, answer: String }
  static SHOWN = 6000

  connect() {
    this.typing = Promise.resolve()
    this.observer = new MutationObserver(records => this.arrived(records))
    this.observer.observe(this.cardTarget, { childList: true, subtree: true })
  }

  disconnect() {
    this.observer.disconnect()
    clearTimeout(this.timer)
  }

  // Enter sends; Shift+Enter starts a new line.
  enter(event) {
    if (event.shiftKey || event.isComposing) return
    event.preventDefault()
    this.send()
  }

  async send(event) {
    event?.preventDefault()
    if (this.working) return
    if (!this.inputTarget.value.trim() && !this.fileTarget.files.length) return

    this.dismiss({ now: true })
    this.closeQuestion()
    this.lock(true)
    this.working = true
    this.field.classList.add("working")
    await AutosaveController.flushAll()
    const body = new FormData(this.formTarget)
    this.inputTarget.value = ""
    this.fileTarget.value = ""
    const bar = this.barTarget
    try {
      const response = await fetch(this.formTarget.action, {
        method: "POST", body,
        headers: { "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content, Accept: "text/vnd.turbo-stream.html" }
      })
      if (!response.headers.get("Content-Type")?.includes("turbo-stream")) return this.finish()
      const stream = await response.text()
      // A reply that came back faster than this response (a quick failure) already replaced the bar: keep it.
      if (this.barTarget === bar) window.Turbo.renderStreamMessage(stream)
    } catch (error) {
      console.error(error)
      this.finish()
    }
  }

  // The bar the server just put in: the step it's on, or how it ended. The card unlocks once what the assistant
  // wrote has been typed out.
  async barTargetConnected(bar) {
    clearTimeout(this.timer)
    const state = bar.dataset.state
    if (!state || state === "working") return

    this.stop()
    bar.classList.add("waiting")
    await this.typing
    this.lock(false)
    bar.classList.remove("waiting")
    if (state === "done") this.timer = setTimeout(() => this.dismiss(), this.constructor.SHOWN)
  }

  // The assistant's question, once what it wrote before it has been typed out. The field waits for its answer.
  async questionTargetConnected(question) {
    if (!question.childElementCount) return

    this.stop()
    this.inputTarget.placeholder = this.answerValue
    question.classList.add("waiting")
    await this.typing
    question.classList.remove("waiting")
  }

  // × on the question: it goes, and so does the lock. What's written next still answers it.
  closeQuestion() {
    if (!this.hasQuestionTarget) return
    this.questionTarget.replaceChildren()
    this.inputTarget.placeholder = this.placeholderValue
    if (!this.working) this.lock(false)
  }

  // An edit of yours on the card keeps what the assistant wrote: its answer leaves.
  edited(event) {
    if (this.formTarget.contains(event.target)) return
    if (this.hasBarTarget && this.barTarget.dataset.state && this.barTarget.dataset.state !== "working") this.dismiss()
  }

  // The upload button in the question's bubble, when it asks for a picture or a PDF.
  upload({ params: { accept } }) {
    this.fileTarget.accept = accept
    this.fileTarget.click()
  }

  dismiss({ now = false } = {}) {
    clearTimeout(this.timer)
    const bar = this.hasBarTarget && this.barTarget
    if (!bar || !bar.dataset.state || bar.dataset.state === "working") return
    const clear = () => { bar.replaceChildren(); bar.dataset.state = ""; bar.classList.remove("leaving") }
    if (now) return clear()
    bar.classList.add("leaving")
    setTimeout(clear, 400)
  }

  stop() {
    this.working = false
    this.field.classList.remove("working")
  }

  // It ended without a question: the card can be edited again.
  finish() {
    this.stop()
    this.lock(false)
  }

  lock(locked) {
    const page = this.element.closest(".company")
    page?.classList.toggle("locked", locked)
    for (const element of [ this.cardTarget, page?.querySelector(".types") ]) if (element) element.inert = locked
  }

  // Changes from the assistant, while it works: each new title or block is typed out after the one before.
  arrived(records) {
    if (!this.working) return
    for (const record of records) {
      for (const node of record.addedNodes) {
        if (node.nodeType === 1 && (node.matches("form.part") || node.id === "topic_title")) this.typing = this.typing.then(() => this.typeOut(node))
      }
    }
  }

  async typeOut(node) {
    const fields = [ ...node.querySelectorAll("textarea, input[type=text], input:not([type])") ].filter(field => field.value)
    const texts = fields.map(field => field.value)
    fields.forEach(field => (field.value = ""))
    const writing = node.querySelector(".card-name") || node
    writing.classList.add("writing")
    for (const [ index, field ] of fields.entries()) {
      const delay = field.classList.contains("card-name") ? 14 : 8
      for (let length = 1; length <= texts[index].length; length++) {
        field.value = texts[index].slice(0, length)
        await new Promise(resolve => setTimeout(resolve, delay))
      }
    }
    writing.classList.remove("writing")
  }

  get field() {
    return this.formTarget.querySelector(".ai-field")
  }
}
