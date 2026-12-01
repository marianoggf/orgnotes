import { Controller } from "@hotwired/stimulus"

// The introductory video (decision 69): its picture is HTML whose CSS animations all stand still, and the audio is
// the clock. Whatever second the audio is at, the scene of that second shows and each of its animations is put at
// the time since the scene started, so playing, pausing and jumping along the bar need nothing else. Before the
// first play it stands on the first scene's end, as a poster.
export default class extends Controller {
  static targets = [ "stage", "scene", "audio", "says", "play", "track", "time" ]
  static values = { length: Number, lines: Array, audio: String }

  connect() {
    this.starts = this.sceneTargets.map(scene => Number(scene.dataset.start))
    this.poster = (this.starts[1] ?? this.lengthValue) - 0.05
    this.at = 0
    // The stage gets its size when the welcome is shown and when the page gets wider or narrower.
    this.resizes = new ResizeObserver(() => this.fit())
    this.resizes.observe(this.stageTarget)
  }

  disconnect() {
    this.audioTarget.pause()
    this.resizes.disconnect()
    cancelAnimationFrame(this.frame)
  }

  // Some scenes grow as they play. The stage is given the height of the tallest moment of any of them, found by
  // running each one through, so the page under the video never moves.
  fit() {
    const width = this.stageTarget.offsetWidth
    // No width: another question is showing in the welcome's place. The voice stops, and the stage is fitted again
    // when the welcome comes back, with its animations made anew.
    if (!width) {
      this.width = 0
      return this.audioTarget.pause()
    }
    if (width === this.width) return
    this.width = width
    this.stageTarget.style.removeProperty("--tallest")
    let tallest = 0
    this.sceneTargets.forEach((scene, index) => {
      const animations = scene.getAnimations({ subtree: true })
      const length = (this.starts[index + 1] ?? this.lengthValue) - this.starts[index]
      for (let step = 0; step <= 16; step++) {
        animations.forEach(animation => { animation.currentTime = length * step / 16 * 1000 })
        tallest = Math.max(tallest, scene.offsetHeight)
      }
    })
    this.stageTarget.style.setProperty("--tallest", `${tallest}px`)
    this.show(this.at)
    this.load()
  }

  // The audio is fetched whole, once the video is on screen: a file served without byte ranges can't be jumped
  // through, and one held in memory always can.
  load() {
    this.loaded ||= fetch(this.audioValue).then(response => response.blob()).then(blob => {
      this.audioTarget.src = URL.createObjectURL(blob)
    })
    return this.loaded
  }

  async toggle() {
    const audio = this.audioTarget
    if (!audio.paused) return audio.pause()
    await this.load()
    audio.currentTime = this.state === "ended" ? 0 : this.at
    audio.play()
  }

  playing() {
    this.state = "playing"
    this.follow()
  }

  paused() {
    if (!this.audioTarget.ended) this.state = "paused"
  }

  ended() {
    this.state = "ended"
    this.show(this.lengthValue)
  }

  subtitles(event) {
    const on = this.element.dataset.subtitles !== "on"
    this.element.dataset.subtitles = on ? "on" : "off"
    event.currentTarget.setAttribute("aria-pressed", on)
  }

  grab(event) {
    this.trackTarget.setPointerCapture(event.pointerId)
    this.drag(event)
  }

  drag(event) {
    if (!this.trackTarget.hasPointerCapture(event.pointerId)) return
    const box = this.trackTarget.getBoundingClientRect()
    this.jump((event.clientX - box.left) / box.width * this.lengthValue)
  }

  step(event) {
    const by = { ArrowLeft: -5, ArrowRight: 5 }[event.key]
    if (!by) return
    event.preventDefault()
    this.jump(this.at + by)
  }

  jump(seconds) {
    const at = Math.min(Math.max(seconds, 0), this.lengthValue - 0.5)
    if (this.state === "playing") this.audioTarget.currentTime = at
    else this.state = "paused"
    this.show(at)
  }

  follow() {
    if (this.audioTarget.paused) return
    this.show(this.audioTarget.currentTime)
    this.frame = requestAnimationFrame(() => this.follow())
  }

  // The whole picture at one second of the video.
  show(seconds) {
    this.at = Math.min(seconds, this.lengthValue)
    const pictured = this.state === "idle" ? this.poster : this.at
    const current = this.starts.findLastIndex(start => start <= pictured)
    this.sceneTargets.forEach((scene, index) => scene.classList.toggle("on", index === current))
    // The animations are asked for each time: they are made anew whenever the welcome is shown again.
    this.stageTarget.getAnimations({ subtree: true }).forEach(animation => {
      const scene = animation.effect.target.closest(".intro-video-scene")
      if (scene) animation.currentTime = (pictured - Number(scene.dataset.start)) * 1000
    })

    const line = this.linesValue.find(line => this.at >= line.from - 0.15 && this.at <= line.to + 0.3)
    this.saysTarget.textContent = this.state !== "idle" && line ? line.text : ""
    this.trackTarget.style.setProperty("--played", this.at / this.lengthValue)
    this.trackTarget.setAttribute("aria-valuenow", Math.round(this.at))
    this.timeTarget.textContent = `${this.clock(this.at)} / ${this.clock(this.lengthValue)}`
  }

  clock(seconds) {
    return `${Math.floor(seconds / 60)}:${String(Math.floor(seconds % 60)).padStart(2, "0")}`
  }

  get state() {
    return this.element.dataset.state
  }

  set state(state) {
    this.element.dataset.state = state
    const { play, pause, again } = this.playTarget.dataset
    this.playTarget.setAttribute("aria-label", { playing: pause, ended: again }[state] || play)
  }
}
