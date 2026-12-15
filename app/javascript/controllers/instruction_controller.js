import { Controller } from "@hotwired/stimulus"
import AutosaveController from "controllers/autosave_controller"

// Instructions for the assistant from the field under the card form's card. What you write is sent (after anything
// still being saved) and the bar under the field takes over: the server replaces it with the step it's on, and
// empties it when it's done (or says what went wrong, until you edit the card). Meanwhile what it changes on the
// card arrives over the page's Turbo Stream and is typed out, fast. A question comes in the bubble over the card
// instead, and the field says to answer it there; so does an answer that changed nothing on the card. From the
// moment it's sent until the assistant ends without a question, the card and the parts to add are locked: only the
// field takes the answer. While it works, the × at the end of the field or Esc stops it: the server answers like a
// resync, with word of it in the bubble. If the page's stream drops meanwhile, what came over it is lost: once it's back, the
// page asks where the field stands.
export default class extends Controller {
  static targets = [ "card", "form", "input", "file", "bar", "question" ]
  static values = { placeholder: String, answer: String, stateUrl: String }

  connect() {
    this.typing = Promise.resolve()
    this.observer = new MutationObserver(records => this.arrived(records))
    this.observer.observe(this.cardTarget, { childList: true, subtree: true })
    this.streams = new MutationObserver(records => {
      if (this.locked && records.some(record => record.target.hasAttribute("connected"))) this.resync()
    })
    this.streams.observe(document.body, { attributes: true, attributeFilter: [ "connected" ], subtree: true })
  }

  disconnect() {
    this.observer.disconnect()
    this.streams.disconnect()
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
    const files = [ ...this.formTarget.querySelectorAll("input[type=file]") ].some(input => input.files.length) ||
      this.formTarget.querySelector("input[name='file_ids[]']") !== null
    if (!this.inputTarget.value.trim() && !files) return

    this.dismiss({ now: true })
    this.closeQuestion()
    this.start()
    await AutosaveController.flushAll()
    const body = new FormData(this.formTarget)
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
  // wrote has been typed out. A page opened while it works starts out waiting.
  async barTargetConnected(bar) {
    const state = bar.dataset.state
    if (state === "working" && !this.working) this.start()
    if (!state || state === "working") return

    if (state === "done") this.empty()
    this.stop()
    bar.classList.add("waiting")
    await (this.typing || Promise.resolve())
    this.lock(false)
    bar.classList.remove("waiting")
  }

  // The assistant's question, once what it wrote before it has been typed out: the card stays locked and the
  // field waits for its answer. An answer that changed nothing unlocks it instead.
  async questionTargetConnected(question) {
    const bubble = question.querySelector(".ask")
    if (!bubble) return

    const asking = bubble.dataset.asking === "true"
    this.empty()
    this.stop()
    if (asking) {
      this.lock(true)
      this.inputTarget.placeholder = this.answerValue
    }
    question.classList.add("waiting")
    await (this.typing || Promise.resolve())
    question.classList.remove("waiting")
    if (!asking) this.lock(false)
  }

  // × or Esc while it works. Esc in an open modal is the modal's.
  interrupt(event) {
    if (!this.working || document.querySelector("dialog[open]")) return
    event.preventDefault()
    this.resync("DELETE")
  }

  // Where the field stands, from the server: the bar, the bubble and, once the assistant is done, the card.
  async resync(method = "GET") {
    try {
      const response = await fetch(this.stateUrlValue, {
        method, headers: { Accept: "text/vnd.turbo-stream.html", "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content }
      })
      if (response.ok && response.headers.get("Content-Type")?.includes("turbo-stream")) window.Turbo.renderStreamMessage(await response.text())
    } catch (error) {
      console.error(error)
    }
  }

  // × on the question: it goes, and so does the lock. What's written next still answers it.
  closeQuestion() {
    if (!this.hasQuestionTarget) return
    this.questionTarget.replaceChildren()
    this.inputTarget.placeholder = this.placeholderValue
    if (!this.working) this.lock(false)
  }

  // An edit of yours on the card takes away what went wrong.
  edited(event) {
    if (this.formTarget.contains(event.target) || event.target.closest(".feedback")) return
    if (this.hasBarTarget && this.barTarget.dataset.state && this.barTarget.dataset.state !== "working") this.dismiss()
  }

  // The upload button in the question's bubble, when it asks for a picture or a PDF.
  upload({ params: { accept } }) {
    this.fileTarget.accept = accept
    this.fileTarget.click()
  }

  dismiss({ now = false } = {}) {
    const bar = this.hasBarTarget && this.barTarget
    if (!bar || !bar.dataset.state || bar.dataset.state === "working") return
    const clear = () => { bar.replaceChildren(); bar.dataset.state = ""; bar.classList.remove("leaving") }
    if (now) return clear()
    bar.classList.add("leaving")
    setTimeout(clear, 400)
  }

  // What was sent stays in the field, muted and read-only, until the assistant answers; then it goes. If it fails,
  // it stays, to send again.
  start() {
    this.working = true
    this.field.classList.add("working")
    this.inputTarget.readOnly = true
    this.lock(true)
  }

  stop() {
    this.working = false
    this.field.classList.remove("working")
    this.inputTarget.readOnly = false
  }

  // What was sent got its answer: the text goes, and so do the files attached with it (attachments controller).
  empty() {
    this.inputTarget.value = ""
    this.dispatch("cleared")
  }

  // It ended without a question: the card can be edited again.
  finish() {
    this.stop()
    this.lock(false)
  }

  get locked() {
    return this.element.closest(".company")?.classList.contains("locked")
  }

  lock(locked) {
    const page = this.element.closest(".company")
    page?.classList.toggle("locked", locked)
    this.cardTarget.inert = locked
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
