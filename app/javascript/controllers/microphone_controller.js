import { Controller } from "@hotwired/stimulus"

// The microphone at the end of the AI's text field. A click starts listening, in Argentine Spanish only, and what's
// said is written in the field as it's said: each word arrives in the AI's gradient, and the ones the browser is
// still guessing change as it hears more. Twenty seconds without a word, a second click or a press outside end it
// and leave the words in the input, after what was typed, as if typed (the search narrows down); nothing is sent.
// Esc drops what was said. The browser does the listening (Chrome and Safari); where it can't, there's no
// microphone. The wave by the stop button moves with the microphone's sound (decision 28).
export default class extends Controller {
  static targets = [ "button", "words", "status", "wave" ]
  static values = { speak: String, stop: String, listening: String, noMicrophone: String, notHeard: String }
  static SILENCE = 20000

  connect() {
    this.Recognition = window.SpeechRecognition || window.webkitSpeechRecognition
    if (!this.Recognition) this.buttonTarget.hidden = true
    this.placeholder = this.input.placeholder
    // The words take the text's place: on the card form the text sits under the files waiting for the assistant,
    // and the words beside them were pushed to the field's right half.
    this.input.after(this.wordsTarget.parentElement)
  }

  disconnect() {
    clearTimeout(this.quiet)
    this.recognition?.abort()
    this.quieten()
  }

  toggle() {
    if (this.recognition) this.finish()
    else this.start()
  }

  start() {
    if (this.element.classList.contains("working")) return

    const typed = this.input.value.trim()
    const recognition = this.recognition = new this.Recognition()
    recognition.lang = "es-AR"
    recognition.interimResults = true
    recognition.continuous = true
    this.kept = ""
    this.said = ""
    this.ending = false
    this.dropped = false
    this.failed = null
    this.input.placeholder = this.placeholder
    this.show(typed, "")

    recognition.onresult = event => {
      let final = "", guess = ""
      for (const result of event.results) {
        if (result.isFinal) final += result[0].transcript
        else guess += result[0].transcript
      }
      this.said = `${final} ${guess}`
      this.show(`${typed} ${this.kept} ${final}`, guess)
      this.hush()
    }
    recognition.onerror = event => {
      if (event.error === "not-allowed" || event.error === "service-not-allowed") this.failed = this.noMicrophoneValue
      else if (event.error !== "no-speech" && event.error !== "aborted") this.failed = this.notHeardValue
    }
    recognition.onend = () => this.ended(recognition, typed)

    recognition.start()
    this.hush()
    this.meter(recognition)
    this.element.classList.add("listening")
    this.label(this.stopValue, true)
    this.statusTarget.textContent = this.listeningValue
  }

  // Listening ends after this long without a word.
  hush() {
    clearTimeout(this.quiet)
    this.quiet = setTimeout(() => this.finish(), this.constructor.SILENCE)
  }

  finish() {
    this.ending = true
    this.recognition?.stop()
  }

  ended(recognition, typed) {
    if (this.recognition !== recognition) return

    // The browser stops on its own after a few quiet seconds: it starts again, keeping what was said, until the
    // twenty seconds are up.
    if (!this.ending && !this.failed) {
      this.kept = this.tidy(`${this.kept} ${this.said}`)
      this.said = ""
      try {
        return recognition.start()
      } catch (error) {
        console.error(error)
      }
    }

    clearTimeout(this.quiet)
    this.recognition = null
    this.quieten()
    this.element.classList.remove("listening")
    this.label(this.speakValue, false)
    this.statusTarget.textContent = this.failed || ""

    const said = this.dropped ? "" : this.tidy(`${this.kept} ${this.said}`)
    if (said) {
      this.input.value = this.tidy(`${typed} ${said}`)
      this.input.dispatchEvent(new Event("input", { bubbles: true }))
    }
    if (this.failed) this.input.placeholder = this.failed
    this.input.focus()
    this.input.setSelectionRange?.(this.input.value.length, this.input.value.length)
  }

  // Esc ends the listening and drops what was said; a search box isn't emptied by it.
  escape(event) {
    if (!this.recognition) return
    event.preventDefault()
    this.ending = true
    this.dropped = true
    this.recognition.abort()
  }

  outside(event) {
    if (this.recognition && !this.element.contains(event.target)) this.finish()
  }

  // The words in the field: the ones already there stay, so only a new or changed word arrives in colour.
  show(settled, guess) {
    const words = [ ...this.tidy(settled).split(" "), ...this.tidy(guess).split(" ") ].filter(Boolean)
    const shown = [ ...this.wordsTarget.children ]
    let same = 0
    while (same < shown.length && same < words.length && shown[same].textContent === words[same]) same++
    shown.slice(same).forEach(word => word.remove())
    for (const word of words.slice(same)) {
      const element = document.createElement("i")
      element.textContent = word
      if (this.recognition && this.said) element.className = "new"
      this.wordsTarget.append(element)
    }
  }

  // The wave follows the sound: five bands of the voice's range, the lowest in the middle bar. Without access to
  // the sound, or with reduced motion, the bars keep their own animation. So on Android too: it gives the
  // microphone's sound to one listener only, and once the wave opened it the browser's listening heard silence.
  async meter(recognition) {
    if (!navigator.mediaDevices?.getUserMedia || matchMedia("(prefers-reduced-motion: reduce)").matches) return
    if (/Android/i.test(navigator.userAgent)) return
    let stream
    try {
      stream = await navigator.mediaDevices.getUserMedia({ audio: true })
    } catch {
      return
    }
    if (this.recognition !== recognition) return stream.getTracks().forEach(track => track.stop())

    const context = new AudioContext()
    const analyser = Object.assign(context.createAnalyser(), { fftSize: 256, smoothingTimeConstant: 0.75 })
    context.createMediaStreamSource(stream).connect(analyser)
    const levels = new Uint8Array(analyser.frequencyBinCount)
    const hertz = context.sampleRate / analyser.fftSize
    const bands = [ [ 1800, 3500 ], [ 500, 1000 ], [ 90, 500 ], [ 1000, 1800 ], [ 3500, 6000 ] ]
      .map(([ low, high ]) => [ Math.max(1, Math.round(low / hertz)), Math.round(high / hertz) ])
    const bars = [ ...this.waveTarget.children ]
    this.sound = { stream, context }
    this.waveTarget.classList.add("metered")

    const draw = () => {
      analyser.getByteFrequencyData(levels)
      bands.forEach(([ from, to ], index) => {
        let sum = 0
        for (let bin = from; bin <= to; bin++) sum += levels[bin]
        const level = sum / (to - from + 1) / 255
        bars[index].style.transform = `scaleY(${(0.2 + Math.min(1, level * 2) * 0.8).toFixed(2)})`
      })
      this.sound.frame = requestAnimationFrame(draw)
    }
    draw()
  }

  quieten() {
    if (!this.sound) return
    cancelAnimationFrame(this.sound.frame)
    this.sound.stream.getTracks().forEach(track => track.stop())
    this.sound.context.close()
    this.sound = null
    this.waveTarget.classList.remove("metered")
    for (const bar of this.waveTarget.children) bar.style.transform = ""
  }

  label(text, pressed) {
    this.buttonTarget.setAttribute("aria-label", text)
    this.buttonTarget.title = text
    this.buttonTarget.setAttribute("aria-pressed", pressed)
  }

  tidy(text) {
    return text.replace(/\s+/g, " ").trim()
  }

  get input() {
    return this.element.querySelector("textarea")
  }
}
