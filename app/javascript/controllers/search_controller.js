import { Controller } from "@hotwired/stimulus"

// The box over an organization's cards. Nothing happens as you type or speak: what's written is sent with Enter or
// the arrow, Claude picks the cards it means, and its picks take the list's place. Emptying the box brings the list
// back.
export default class extends Controller {
  static targets = [ "form", "input", "list", "results", "mic" ]
  static values = { noMicrophone: String, notHeard: String }

  connect() {
    this.Recognition = window.SpeechRecognition || window.webkitSpeechRecognition
    if (!this.Recognition) this.micTarget.hidden = true
  }

  disconnect() {
    this.recognition?.abort()
  }

  send(event) {
    if (!this.inputTarget.value.trim()) {
      event.preventDefault()
      return this.clear()
    }
    this.field.classList.add("working")
  }

  stop() {
    this.field.classList.remove("working")
  }

  // The picks the server just put in.
  resultsTargetConnected() {
    this.stop()
    this.listTarget.hidden = true
  }

  typed() {
    if (!this.inputTarget.value.trim()) this.clear()
  }

  clear() {
    if (this.hasResultsTarget) this.resultsTarget.remove()
    this.listTarget.hidden = false
  }

  // The microphone: a click starts it and what you say is written in the box, after what was there; a pause or a
  // second click stops it. It never sends: that's still Enter or the arrow. Chrome does the listening, in Spanish.
  listen() {
    if (this.recognition) return this.recognition.stop()

    const typed = this.inputTarget.value.trim()
    const recognition = this.recognition = new this.Recognition()
    let quiet
    recognition.lang = "es-AR"
    recognition.interimResults = true
    recognition.continuous = true
    recognition.onresult = event => {
      this.inputTarget.value = [ typed, ...[ ...event.results ].map(result => result[0].transcript) ].join(" ").replace(/\s+/g, " ").trim()
      clearTimeout(quiet)
      quiet = setTimeout(() => recognition.stop(), 2200)
    }
    recognition.onerror = event => {
      if (event.error === "not-allowed" || event.error === "service-not-allowed") this.hint(this.noMicrophoneValue)
      else if (![ "no-speech", "aborted" ].includes(event.error)) this.hint(this.notHeardValue)
    }
    recognition.onend = () => {
      clearTimeout(quiet)
      if (this.recognition === recognition) this.recognition = null
      this.field.classList.remove("listening")
      this.inputTarget.focus()
    }
    recognition.start()
    this.field.classList.add("listening")
  }

  // What went wrong with the microphone, in the empty box until something's written.
  hint(text) {
    if (!this.inputTarget.value.trim()) this.inputTarget.placeholder = text
  }

  get field() {
    return this.formTarget.querySelector(".ai-field")
  }
}
