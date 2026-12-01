import { Controller } from "@hotwired/stimulus"

// The introductory video (decision 69): its picture is HTML whose CSS animations all stand still, and the audio is
// the clock. Whatever second the audio is at, the scene of that second shows and each of its animations is put at
// the time since the scene started, so playing, pausing and jumping along the bar need nothing else. Before the
// first play it stands on the first scene's end, as a poster.
//
// A pointer moves over the picture as a mouse's would over the app. The scenes mark what it presses and when
// (data-cursor, see faqs/_intro_video), and it is drawn from the second too: on the last thing it had to be on,
// and on its way to the next one in the moments before.
const TRAVEL = 0.6, PRESS = 0.45

export default class extends Controller {
  static targets = [ "stage", "scene", "audio", "says", "play", "track", "time", "cursor" ]
  static values = { length: Number, lines: Array, audio: String }

  connect() {
    this.starts = this.sceneTargets.map(scene => Number(scene.dataset.start))
    this.poster = (this.starts[1] ?? this.lengthValue) - 0.05
    this.at = 0
    // A scene that slides away stays in the picture for as long as the slide takes.
    this.slide = parseFloat(getComputedStyle(this.stageTarget).getPropertyValue("--slide"))
    this.spots = this.sceneTargets.flatMap((scene, index) => this.spotsOf(scene, index)).sort((one, other) => one.at - other.at)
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
      const length = this.lengthOf(index)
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
    const sliding = pictured - this.starts[current] < this.slide
    this.sceneTargets.forEach((scene, index) => {
      scene.classList.toggle("on", index === current || (index === current - 1 && sliding && "leaves" in scene.dataset))
    })
    // The animations are asked for each time: they are made anew whenever the welcome is shown again. What is
    // inside a scene stops at the scene's end, so a demo doesn't start over while its scene slides away.
    this.stageTarget.getAnimations({ subtree: true }).forEach(animation => {
      const scene = animation.effect.target.closest(".intro-video-scene")
      if (!scene) return
      const since = pictured - Number(scene.dataset.start)
      const whole = animation.effect.target === scene ? since : Math.min(since, this.lengthOf(this.sceneTargets.indexOf(scene)))
      animation.currentTime = whole * 1000
    })
    this.point(pictured)

    const line = this.linesValue.find(line => this.at >= line.from - 0.15 && this.at <= line.to + 0.3)
    this.saysTarget.textContent = this.state !== "idle" && line ? line.text : ""
    this.trackTarget.style.setProperty("--played", this.at / this.lengthValue)
    this.trackTarget.setAttribute("aria-valuenow", Math.round(this.at))
    this.timeTarget.textContent = `${this.clock(this.at)} / ${this.clock(this.lengthValue)}`
  }

  // How long a scene lasts.
  lengthOf(index) {
    return (this.starts[index + 1] ?? this.lengthValue) - this.starts[index]
  }

  // What a scene has the pointer on, and at which second of the video. A demo's marks are parts of its loop, which
  // lasts a little longer than its scene (--stretch).
  spotsOf(scene, index) {
    const loop = this.lengthOf(index) * parseFloat(getComputedStyle(scene).getPropertyValue("--stretch"))
    return [ ...scene.querySelectorAll("[data-cursor]") ].flatMap(element => element.dataset.cursor.split(" ").map(mark => ({
      element, scene, press: !mark.endsWith("~"),
      at: this.starts[index] + (mark.includes("%") ? parseFloat(mark) / 100 * loop : parseFloat(mark))
    })))
  }

  // The pointer at one second of the video. Before its first spot it waits in a corner of the picture.
  point(seconds) {
    const next = this.spots.findIndex(spot => spot.at > seconds)
    const last = this.spots[(next < 0 ? this.spots.length : next) - 1], coming = this.spots[next]
    const from = last ? this.place(last) : { x: this.stageTarget.offsetWidth * 0.78, y: this.stageTarget.offsetHeight * 0.72 }
    let { x, y } = from
    if (coming) {
      const travel = Math.min(TRAVEL, coming.at - (last?.at ?? 0))
      const gone = Math.min(Math.max((seconds - coming.at + travel) / travel, 0), 1)
      const eased = gone * gone * (3 - 2 * gone), to = this.place(coming)
      x += (to.x - x) * eased
      y += (to.y - y) * eased
    }
    const style = this.cursorTarget.style
    style.setProperty("--x", `${x.toFixed(1)}px`)
    style.setProperty("--y", `${y.toFixed(1)}px`)
    style.setProperty("--click", last?.press ? Math.min((seconds - last.at) / PRESS, 1).toFixed(3) : 1)
  }

  // Where a spot is on the stage, as if its page stood still: the pointer doesn't slide with the pages. A page is
  // the spot's scene, or inside the cards' demo the company's page and the card's form, which slide in their box.
  // The pointer does follow what moves inside a page, as a part that is dragged.
  place({ element, scene }) {
    const page = element.closest(".faq-demo-scenes > *") || scene
    const box = element.getBoundingClientRect(), slid = page.getBoundingClientRect(), whole = scene.getBoundingClientRect()
    const still = page === scene ? whole : page.parentElement.getBoundingClientRect()
    return {
      x: scene.offsetLeft + still.left - whole.left + box.left - slid.left + box.width * Number(element.dataset.cursorX ?? 0.5),
      y: scene.offsetTop + still.top - whole.top + box.top - slid.top + box.height * 0.55
    }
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
