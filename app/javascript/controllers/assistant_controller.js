import { Controller } from "@hotwired/stimulus"
import AutosaveController from "controllers/autosave_controller"

// The assistant's widget: the round button opens and closes the panel, which also opens by itself when the
// assistant says something, and closes with Esc or a press outside it. What you type or say is sent to the server (after anything still being saved on the
// form), and the answer comes back over the page's Turbo Stream. One message at a time.
export default class extends Controller {
  static targets = [ "thread", "form", "input", "mic", "file", "launcher" ]
  static values = { noMicrophone: String, notHeard: String }

  connect() {
    this.Recognition = window.SpeechRecognition || window.webkitSpeechRecognition
    if (!this.Recognition) this.micTarget.hidden = true
    this.observer = new MutationObserver(records => this.arrived(records))
    this.observer.observe(this.threadTarget, { childList: true, subtree: true })
  }

  disconnect() {
    this.observer.disconnect()
    this.recognition?.abort()
  }

  toggle() {
    this.open(!this.element.classList.contains("open"))
  }

  open(open = true) {
    this.element.classList.toggle("open", open)
    this.launcherTarget.setAttribute("aria-expanded", open)
    if (open) {
      this.scrollDown()
      this.inputTarget.focus({ preventScroll: true })
    }
  }

  // A press anywhere outside the widget closes it; the conversation stays as it was for the next time it opens.
  outside(event) {
    if (this.element.classList.contains("open") && !this.element.contains(event.target)) this.open(false)
  }

  escape() {
    if (this.recognition) this.recognition.abort()
    else {
      this.open(false)
      this.launcherTarget.focus()
    }
  }

  enter(event) {
    if (event.shiftKey || event.isComposing) return
    event.preventDefault()
    this.send()
  }

  async send(event) {
    event?.preventDefault()
    if (this.working) return
    if (!this.inputTarget.value.trim() && !this.fileTarget.files.length) return

    this.working = true
    this.element.classList.add("working")
    this.element.querySelectorAll(".ai-upload").forEach(button => button.remove())
    await AutosaveController.flushAll()
    const body = new FormData(this.formTarget)
    this.inputTarget.value = ""
    this.fileTarget.value = ""
    try {
      const response = await fetch(this.formTarget.action, {
        method: "POST", body,
        headers: { "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content, Accept: "text/vnd.turbo-stream.html" }
      })
      if (response.headers.get("Content-Type")?.includes("turbo-stream")) window.Turbo.renderStreamMessage(await response.text())
      else this.done()
    } catch (error) {
      console.error(error)
      this.done()
    }
  }

  // The upload button in its bubble, when it asks for a picture or a PDF.
  upload({ params: { accept } }) {
    this.fileTarget.accept = accept
    this.fileTarget.click()
  }

  // A picture goes as a JPEG, 2000px at most on its long side, as in the prototype.
  async attach() {
    const file = this.fileTarget.files[0]
    if (!file) return
    if (file.type.startsWith("image/")) {
      try {
        const bitmap = await createImageBitmap(file)
        const scale = Math.min(1, 2000 / Math.max(bitmap.width, bitmap.height))
        const canvas = Object.assign(document.createElement("canvas"), { width: Math.round(bitmap.width * scale), height: Math.round(bitmap.height * scale) })
        canvas.getContext("2d").drawImage(bitmap, 0, 0, canvas.width, canvas.height)
        const jpeg = await new Promise(resolve => canvas.toBlob(resolve, "image/jpeg", 0.85))
        const files = new DataTransfer()
        files.items.add(new File([ jpeg ], file.name.replace(/\.\w+$/, "") + ".jpg", { type: "image/jpeg" }))
        this.fileTarget.files = files.files
      } catch (error) {
        console.error(error)
      }
    }
    this.send()
  }

  // A bubble came in: the newest stays in view, and an answer opens the panel and ends the wait.
  arrived(records) {
    this.scrollDown()
    const answered = records.some(record => [ ...record.addedNodes ].some(node => node.nodeType === 1 && node.matches(".ai-it")))
    if (answered) {
      this.done()
      this.open()
    }
  }

  done() {
    this.working = false
    this.element.classList.remove("working")
  }

  scrollDown() {
    this.threadTarget.scrollTop = this.threadTarget.scrollHeight
  }

  // The microphone: a click starts it, what you say shows in the box, and a pause or a second click sends it.
  // Chrome does the listening, in Spanish.
  listen() {
    if (this.recognition) return this.recognition.stop()

    const typed = this.inputTarget.value.trim()
    const recognition = this.recognition = new this.Recognition()
    let quiet, failed = false
    recognition.lang = "es-AR"
    recognition.interimResults = true
    recognition.continuous = true
    recognition.onresult = event => {
      this.inputTarget.value = [ typed, ...[ ...event.results ].map(result => result[0].transcript) ].join(" ").replace(/\s+/g, " ").trim()
      clearTimeout(quiet)
      quiet = setTimeout(() => recognition.stop(), 2200)
    }
    recognition.onerror = event => {
      failed = event.error !== "no-speech"
      if (event.error === "not-allowed" || event.error === "service-not-allowed") this.say(this.noMicrophoneValue)
      else if (failed && event.error !== "aborted") this.say(this.notHeardValue)
    }
    recognition.onend = () => {
      clearTimeout(quiet)
      if (this.recognition === recognition) this.recognition = null
      this.element.classList.remove("listening")
      if (!failed && this.inputTarget.value.trim() !== typed) this.send()
    }
    recognition.start()
    this.element.classList.add("listening")
  }

  // A bubble from the widget itself, never sent.
  say(text) {
    const bubble = document.createElement("div")
    bubble.className = "ai-msg ai-it"
    bubble.textContent = text
    document.getElementById("assistant_thread").append(bubble)
  }
}
