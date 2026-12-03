import { Controller } from "@hotwired/stimulus"

// The introductory video (decision 71): its picture is HTML whose CSS animations all stand still, and the audio is
// the clock. Whatever second the audio is at, the scene of that second shows and each of its animations is put at
// the time since the scene started, so playing, pausing and jumping along the bar need nothing else. Before the
// first play it stands on the first scene's start, its welcome, as a poster.
//
// A scene's demo is a loop of CSS animations. It plays through its scene, or, when the scene has cues (data-cues,
// IntroVideo::Scene#cues), it is at each part of its loop when the voice gets to it: [ seconds into the scene, percent
// of the loop ], evenly between two of them.
//
// A pointer moves over the picture as a mouse's would over the app. The scenes mark what it presses and when
// (data-cursor, see faqs/_intro_video), and it is drawn from the second too: on the last thing it had to be on,
// and on its way to the next one in the moments before.
//
// A card's video (decision 92) plays the same way, with its music apart (the music target): it plays softly, over and
// over, while the voice does. It has subtitles too (decision 100): the piece of what the voice says that is on at that
// second shows, once the video has been played, when they were turned on. A button beside CC opens a slider beside the
// video that sets how dark their band is; a click anywhere else closes it.
const TRAVEL = 0.6, PRESS = 0.45, MUSIC = 0.12

export default class extends Controller {
  static targets = [ "stage", "scene", "audio", "play", "track", "time", "cursor", "music", "subtitle", "tune", "shade" ]
  static values = { length: Number, audio: String }

  connect() {
    this.starts = this.sceneTargets.map(scene => Number(scene.dataset.start))
    this.at = 0
    // A scene that slides away stays in the picture for as long as the slide takes.
    this.slide = parseFloat(getComputedStyle(this.stageTarget).getPropertyValue("--slide"))
    this.cues = this.sceneTargets.map(scene => scene.dataset.cues && JSON.parse(scene.dataset.cues))
    // A demo's loop lasts a little longer than its scene (--stretch), so it never starts over.
    this.loops = this.sceneTargets.map((scene, index) => this.lengthOf(index) * parseFloat(getComputedStyle(scene).getPropertyValue("--stretch")))
    this.spots = this.sceneTargets.flatMap((scene, index) => this.spotsOf(scene, index)).sort((one, other) => one.at - other.at)
    // The stage gets its size when the welcome is shown and when the page gets wider or narrower.
    this.resizes = new ResizeObserver(() => this.fit())
    this.resizes.observe(this.stageTarget)
  }

  disconnect() {
    this.audioTarget.pause()
    if (this.hasMusicTarget) this.musicTarget.pause()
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
      if (this.hasMusicTarget) this.musicTarget.pause()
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

  // One video plays at a time: the question about Claude has two on its page.
  playing() {
    const own = [ this.audioTarget, ...this.musicTargets ]
    document.querySelectorAll("audio").forEach(audio => { if (!own.includes(audio)) audio.pause() })
    if (this.hasMusicTarget) {
      // Drawn by Turbo (a visit, the modal's answer) the element was made in a document that loads nothing, and it
      // gave up on its file there: it's told to look again, or the music never plays.
      if (this.musicTarget.error) this.musicTarget.load()
      this.musicTarget.volume = MUSIC
      this.musicTarget.play()
    }
    this.state = "playing"
    this.follow()
  }

  paused() {
    if (this.hasMusicTarget) this.musicTarget.pause()
    if (!this.audioTarget.ended) this.state = "paused"
  }

  ended() {
    if (this.hasMusicTarget) this.musicTarget.currentTime = 0
    this.state = "ended"
    this.show(this.lengthValue)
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
    const pictured = this.state === "idle" ? 0 : this.at
    const current = this.starts.findLastIndex(start => start <= pictured)
    const sliding = pictured - this.starts[current] < this.slide
    this.sceneTargets.forEach((scene, index) => {
      scene.classList.toggle("on", index === current || (index === current - 1 && sliding && "leaves" in scene.dataset))
    })
    // The animations are asked for each time: they are made anew whenever the welcome is shown again. What is
    // inside a scene stops at the scene's end, so nothing starts over while its scene slides away. An animation
    // as long as the demo's loop is part of the demo, and is where the cues say.
    this.stageTarget.getAnimations({ subtree: true }).forEach(animation => {
      const scene = animation.effect.target.closest(".intro-video-scene")
      if (!scene) return
      const index = this.sceneTargets.indexOf(scene), since = pictured - this.starts[index]
      if (animation.effect.target === scene) animation.currentTime = since * 1000
      else if (Math.abs(animation.effect.getComputedTiming().duration - this.loops[index] * 1000) < 2) animation.currentTime = this.played(index, since) * 1000
      else animation.currentTime = Math.min(since, this.lengthOf(index)) * 1000
    })
    this.point(pictured)
    this.subtitleTargets.forEach(line => {
      line.classList.toggle("on", this.state !== "idle" && pictured >= Number(line.dataset.from) && pictured < Number(line.dataset.to))
    })

    this.trackTarget.style.setProperty("--played", this.at / this.lengthValue)
    this.trackTarget.setAttribute("aria-valuenow", Math.round(this.at))
    this.timeTarget.textContent = `${this.clock(this.at)} / ${this.clock(this.lengthValue)}`
  }

  // How long a scene lasts.
  lengthOf(index) {
    return (this.starts[index + 1] ?? this.lengthValue) - this.starts[index]
  }

  // The second of its demo's loop a scene is at, so many seconds after it started.
  played(index, since) {
    const cues = this.cues[index]
    if (!cues) return Math.min(since, this.lengthOf(index))
    const next = cues.findIndex(([ at ]) => at > since)
    const [ from, low ] = cues.at(next - 1), [ to, high ] = cues.at(next)
    const percent = next > 0 ? low + (high - low) * (since - from) / (to - from) : cues.at(next)[1]
    return percent / 100 * this.loops[index]
  }

  // How many seconds after its scene started a demo first gets to a part of its loop, if it ever does.
  reached(index, percent) {
    const cues = this.cues[index]
    if (!cues) return percent / 100 * this.loops[index]
    for (let next = 1; next < cues.length; next++) {
      const [ from, low ] = cues[next - 1], [ to, high ] = cues[next]
      if (percent >= low && percent <= high && high > low) return from + (to - from) * (percent - low) / (high - low)
    }
  }

  // What a scene has the pointer on, and at which second of the video. A demo's marks are parts of its loop; one
  // the demo never gets to in the video is left out.
  spotsOf(scene, index) {
    return [ ...scene.querySelectorAll("[data-cursor]") ].flatMap(element => element.dataset.cursor.split(" ").map(mark => ({
      element, scene, press: !mark.endsWith("~"),
      at: this.starts[index] + (mark.includes("%") ? this.reached(index, parseFloat(mark)) : parseFloat(mark))
    }))).filter(spot => !Number.isNaN(spot.at))
  }

  // The pointer at one second of the video. It isn't there until a little before its first spot, and comes from a
  // corner of the picture. It leaves when it gets to a spot that is only somewhere to go (.intro-video-rest).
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
    this.cursorTarget.hidden = last ? last.element.matches(".intro-video-rest") : (!coming || seconds < coming.at - 2 * TRAVEL)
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

  subtitle(event) {
    const on = this.element.dataset.subtitles !== "on"
    this.element.dataset.subtitles = on ? "on" : "off"
    event.currentTarget.setAttribute("aria-pressed", on)
    if (!on) this.tuning = false
  }

  tune() {
    this.tuning = !this.tuning
  }

  untune(event) {
    if (this.tuning && !this.tuneTarget.contains(event.target) && !this.shadeTarget.contains(event.target)) this.tuning = false
  }

  get tuning() {
    return this.tuneTarget.getAttribute("aria-expanded") === "true"
  }

  set tuning(open) {
    this.tuneTarget.setAttribute("aria-expanded", open)
  }

  shade(event) {
    this.element.style.setProperty("--card-video-shade", event.currentTarget.value)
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
