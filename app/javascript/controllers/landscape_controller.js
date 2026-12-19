import { Controller } from "@hotwired/stimulus"

// The landscape behind every page (decision 66): sends the condor up now and then, has it beat its wings and fly away
// from the pointer, sends a shooting star across the night sky now and then, and keeps every animation in the
// landscape going from one page to the next. For one hunter, a secret (decision 69): near the condor the pointer turns
// into a sight, and a click on it brings the condor down. At Christmas it also sends Santa's sleigh across the sky
// (decision 134).
//
// The landscape is permanent, so Turbo carries the same element over, but the browser starts its animations again
// when it's moved. Its clock lives on the element, and on each connect every animation is put back where it was.
const MIN_WAIT = 3 * 60_000, MAX_WAIT = 7 * 60_000
const REACH = 120, BACK = 18, STILL_BEATING = 900
const STAR_MIN = 8_000, STAR_MAX = 25_000
const SLEIGH_FIRST = 6_000, SLEIGH_MIN = 2 * 60_000, SLEIGH_MAX = 5 * 60_000
// How the condor flees: calmly from everyone, fast and far from the hunter, who sees the sight within AIM px of it.
const CALM = { flee: 70, far: 150, ease: 2.5 }, HUNTED = { flee: 230, far: 320, ease: 7 }
const AIM = 200, GRAVITY = 1100, SPIN = 540, FEATHERS = 14
const CONTROLS = "a, button, input, textarea, select, label, summary, [contenteditable]"
// Where the sight never shows: the page's list and your menu (decision 109).
const COVERS = ".panel, .me-menu"

export default class extends Controller {
  static targets = [ "dodge", "bird", "sky", "sleigh" ]
  static values = { first: Number }

  connect() {
    this.clock = this.element.landscapeClock ||=
      { epoch: Date.now(), due: null, flight: null, downed: false, sleigh: null, sleighDue: null }
    this.sync()
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) return

    this.offset = { x: 0, y: 0 }
    this.velocity = { x: 0, y: 0 }
    this.fledAt = -Infinity
    this.watch = (event) => this.follow(event)
    this.trigger = (event) => this.fire(event)
    document.addEventListener("pointermove", this.watch)
    document.addEventListener("pointerdown", this.trigger)

    if (this.clock.downed) this.land()
    else if (this.clock.flight) this.waitToLand()
    else this.schedule(this.clock.due ? this.clock.due - Date.now() : this.firstValue * 1000 || null)
    this.nextStar()
    if (this.hasSleighTarget) this.resumeSleigh()
  }

  disconnect() {
    clearTimeout(this.timer)
    clearTimeout(this.starTimer)
    clearTimeout(this.sleighTimer)
    cancelAnimationFrame(this.frame)
    this.frame = null
    document.removeEventListener("pointermove", this.watch)
    document.removeEventListener("pointerdown", this.trigger)
    document.documentElement.classList.remove("is-aiming")
  }

  sync() {
    const now = Date.now()
    this.element.getAnimations({ subtree: true }).forEach((animation) => {
      if (!animation.animationName || animation.animationName === "landscape-shooting") return

      const flying = animation.animationName.startsWith("condor-")
      const sleighing = animation.animationName.startsWith("sleigh-")
      if ((flying && !this.clock.flight) || (sleighing && !this.clock.sleigh)) return
      animation.currentTime = now - (flying ? this.clock.flight : sleighing ? this.clock.sleigh : this.clock.epoch)
    })
  }

  // ---------- the condor's flights

  schedule(wait) {
    wait ??= MIN_WAIT + Math.random() * (MAX_WAIT - MIN_WAIT)
    this.clock.due = Date.now() + wait
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.fly(), Math.max(0, wait))
  }

  // The development panel sends it at once (decision 101), unless it's already up.
  send() {
    if (this.clock.flight || matchMedia("(prefers-reduced-motion: reduce)").matches) return

    clearTimeout(this.timer)
    this.fly()
  }

  fly() {
    this.clock.due = null
    this.clock.flight = Date.now()
    this.waitToLand()
  }

  waitToLand() {
    this.element.classList.add("is-flying")
    this.sync()
    const flight = this.flight("condor-pos", this.birdTarget)
    if (!flight) return this.land()

    flight.finished.then(() => { if (flight.playState === "finished") this.land() }, () => {})
  }

  land() {
    this.clock.flight = null
    this.clock.downed = false
    document.documentElement.classList.remove("is-aiming")
    this.element.classList.remove("is-flying", "is-fleeing")
    this.settle()
    this.schedule()
  }

  flight(name, element) {
    return element.getAnimations().find((animation) => animation.animationName === name)
  }

  // ---------- out of the pointer's way
  // While the pointer is near, the condor keeps veering off, with some inertia, tilting a little as it climbs or
  // drops, at most 70 px a second and 150 px off its path (from the hunter, 230 and 320, with less inertia), beating
  // its wings. Once the pointer is gone it glides again and drifts back.

  follow(event) {
    this.pointer = { x: event.clientX, y: event.clientY }
    this.aim(event)
    if (this.clock.flight && !this.clock.downed && !this.frame) {
      this.last = null
      this.frame = requestAnimationFrame((now) => this.step(now))
    }
  }

  step(now) {
    this.frame = null
    if (!this.clock.flight || this.clock.downed) return

    const { far: limit, ease: pull } = this.pace
    const dt = Math.min(0.05, (now - (this.last ?? now)) / 1000)
    this.last = now
    const want = this.urge(now)
    this.beat(now)
    const ease = 1 - Math.exp(-dt * pull)
    this.velocity.x += (want.x - this.velocity.x) * ease
    this.velocity.y += (want.y - this.velocity.y) * ease
    this.offset.x += this.velocity.x * dt
    this.offset.y += this.velocity.y * dt
    const far = Math.hypot(this.offset.x, this.offset.y)
    if (far > limit) { this.offset.x *= limit / far; this.offset.y *= limit / far }

    const still = Math.hypot(this.offset.x, this.offset.y) < 0.3 && Math.hypot(this.velocity.x, this.velocity.y) < 0.3
    const calm = !this.element.classList.contains("is-fleeing")
    if (still && calm && !want.x && !want.y) return this.settle()

    this.place()
    this.frame = requestAnimationFrame((time) => this.step(time))
  }

  urge(now) {
    const box = this.birdTarget.getBoundingClientRect()
    if (box.width && this.pointer) {
      const dx = box.left + box.width / 2 - this.pointer.x, dy = box.top + box.height / 2 - this.pointer.y
      const distance = Math.hypot(dx, dy) || 1
      if (distance < REACH) {
        this.fledAt = now
        const urge = this.pace.flee * Math.sqrt(1 - distance / REACH)
        return { x: (dx / distance) * urge, y: (dy / distance) * urge - urge * 0.2 }
      }
    }
    const away = Math.hypot(this.offset.x, this.offset.y)
    if (!away) return { x: 0, y: 0 }

    const speed = Math.min(BACK, away * 0.5)
    return { x: (-this.offset.x / away) * speed, y: (-this.offset.y / away) * speed }
  }

  // It beats its wings while it flees and for a moment after, and glides again at mid-beat, the moment the beating
  // wings are closest to the gliding ones, in one frame, so the two never show blended.
  beat(now) {
    if (now - this.fledAt < STILL_BEATING) return this.element.classList.add("is-fleeing")
    if (!this.element.classList.contains("is-fleeing")) return

    const beating = this.flight("condor-flap-fw", this.birdTarget.querySelector(".condor-fw2"))
    const phase = beating ? (beating.currentTime / 1000) % 1 : 0.5
    if (Math.abs(phase - 0.5) > 0.04) return

    this.element.classList.add("is-settling")
    this.element.classList.remove("is-fleeing")
    getComputedStyle(this.element).opacity
    requestAnimationFrame(() => requestAnimationFrame(() => this.element.classList.remove("is-settling")))
  }

  // The offset is in screen pixels; the drawing's units are the landscape's viewBox (1600 wide, sliced to cover).
  place(tilt = Math.max(-7, Math.min(7, this.velocity.y * 0.12))) {
    const svg = this.dodgeTarget.ownerSVGElement.getBoundingClientRect()
    const scale = Math.max(svg.width / 1600, svg.height / 140)
    const box = this.dodgeTarget.getBBox()
    this.dodgeTarget.style.transformOrigin = `${box.x + box.width / 2}px ${box.y + box.height / 2}px`
    this.dodgeTarget.style.transform =
      `translate(${this.offset.x / scale}px, ${this.offset.y / scale}px) rotate(${tilt}deg)`
  }

  settle() {
    this.offset = { x: 0, y: 0 }
    this.velocity = { x: 0, y: 0 }
    cancelAnimationFrame(this.frame)
    this.frame = null
    this.element.classList.remove("is-fleeing")
    this.dodgeTarget.style.transform = ""
  }

  get pace() {
    return this.hunter ? HUNTED : CALM
  }

  // ---------- the hunt (decision 69)
  // Only for the hunter, with a mouse: the body, which every page brings anew, carries what the toast may say. Near
  // the flying condor the pointer is a sight, a click fires (a flash), and one on the condor brings it down: it stops
  // where it was, falls spinning behind the mountains in a shower of feathers, and a toast sends him to hell, unless
  // the page has a sun to say something instead (decision 109). Links and buttons under the sight work as always, and
  // over the list or the menu there's no sight. The next flight comes as any other.

  get hunter() {
    return document.body.dataset.condorShots
  }

  aim(event) {
    const box = this.birdTarget.getBoundingClientRect()
    const near = Boolean(this.hunter) && event.pointerType === "mouse" && Boolean(this.clock.flight) &&
      !this.clock.downed && box.width > 0 && !event.target.closest?.(COVERS) &&
      Math.hypot(box.left + box.width / 2 - event.clientX, box.top + box.height / 2 - event.clientY) < AIM
    document.documentElement.classList.toggle("is-aiming", near)
  }

  fire(event) {
    if (event.pointerType !== "mouse" || event.button !== 0) return
    if (!document.documentElement.classList.contains("is-aiming") || event.target.closest(CONTROLS)) return

    this.flash(event.clientX, event.clientY)
    const box = this.birdTarget.getBoundingClientRect()
    const hit = event.clientX >= box.left - 4 && event.clientX <= box.right + 4 &&
      event.clientY >= box.top - 4 && event.clientY <= box.bottom + 4
    if (hit) this.down(event.clientX, event.clientY)
  }

  down(x, y) {
    this.clock.downed = true
    document.documentElement.classList.remove("is-aiming")
    this.birdTarget.getAnimations({ subtree: true }).forEach((animation) => animation.pause())
    this.element.classList.remove("is-fleeing")
    cancelAnimationFrame(this.frame)
    this.feathers(x, y)
    if (!this.dispatch("downed", { target: document, cancelable: true }).defaultPrevented) this.toast()

    this.velocity = { x: this.velocity.x * 0.4, y: -90 }
    this.spin = 0
    this.last = null
    this.frame = requestAnimationFrame((now) => this.fall(now))
  }

  fall(now) {
    const dt = Math.min(0.05, (now - (this.last ?? now)) / 1000)
    this.last = now
    this.velocity.y += GRAVITY * dt
    this.offset.x += this.velocity.x * dt
    this.offset.y += this.velocity.y * dt
    this.spin += SPIN * dt
    this.place(this.spin)
    if (this.offset.y > innerHeight) return this.land()

    this.frame = requestAnimationFrame((time) => this.fall(time))
  }

  flash(x, y) {
    this.spark("landscape-flash", document.body, x, y)
  }

  feathers(x, y) {
    for (let i = 0; i < FEATHERS; i++) {
      const feather = this.spark("landscape-feather", this.element, x, y)
      feather.style.setProperty("--dx", `${(Math.random() - 0.5) * 180}px`)
      feather.style.setProperty("--dy", `${80 + Math.random() * 160}px`)
      feather.style.setProperty("--from", `${Math.random() * 360}deg`)
      feather.style.setProperty("--turn", `${(Math.random() - 0.5) * 720}deg`)
      feather.style.setProperty("--t", `${1.8 + Math.random() * 1.6}s`)
      feather.classList.toggle("is-pale", i % 3 === 0)
    }
  }

  spark(name, parent, x, y) {
    const spark = document.createElement("i")
    spark.className = name
    spark.style.left = `${x}px`
    spark.style.top = `${y}px`
    spark.addEventListener("animationend", () => spark.remove())
    parent.append(spark)
    return spark
  }

  toast() {
    const shots = JSON.parse(this.hunter)
    const toast = document.createElement("p")
    toast.className = "toast is-condor"
    toast.setAttribute("role", "status")
    toast.textContent = shots[Math.floor(Math.random() * shots.length)]
    toast.addEventListener("animationend", () => toast.remove())
    document.body.append(toast)
  }

  // ---------- shooting stars at night: a streak of light across the top of the sky, every 8 to 25 seconds

  nextStar() {
    clearTimeout(this.starTimer)
    this.starTimer = setTimeout(() => { this.shoot(); this.nextStar() }, STAR_MIN + Math.random() * (STAR_MAX - STAR_MIN))
  }

  // At night only, but the development panel sends one at any hour (decision 101).
  shoot(anyTime = false) {
    if (!anyTime && this.element.dataset.sky !== "night") return

    const star = document.createElement("i")
    star.className = "landscape-shooting"
    star.style.left = `${10 + Math.random() * 65}%`
    star.style.top = `${2 + Math.random() * 22}%`
    star.style.setProperty("--angle", `${18 + Math.random() * 20}deg`)
    star.addEventListener("animationend", () => star.remove())
    this.skyTarget.append(star)
  }

  // ---------- Santa's sleigh at Christmas (decision 134): it crosses the sky from left to right, climbing, a few
  // seconds after the page loads and then every 2 to 5 minutes. As the condor's flight, it goes on from one page to
  // the next.

  resumeSleigh() {
    if (this.clock.sleigh) this.waitForSleigh()
    else this.scheduleSleigh(this.clock.sleighDue ? this.clock.sleighDue - Date.now() : SLEIGH_FIRST)
  }

  scheduleSleigh(wait) {
    wait ??= SLEIGH_MIN + Math.random() * (SLEIGH_MAX - SLEIGH_MIN)
    this.clock.sleighDue = Date.now() + wait
    clearTimeout(this.sleighTimer)
    this.sleighTimer = setTimeout(() => this.rideSleigh(), Math.max(0, wait))
  }

  // The development panel sends it at once (decision 101), unless it's already up.
  sendSleigh() {
    if (!this.hasSleighTarget || this.clock.sleigh || matchMedia("(prefers-reduced-motion: reduce)").matches) return

    clearTimeout(this.sleighTimer)
    this.rideSleigh()
  }

  rideSleigh() {
    this.clock.sleighDue = null
    this.clock.sleigh = Date.now()
    this.waitForSleigh()
  }

  waitForSleigh() {
    this.element.classList.add("is-sleighing")
    this.sync()
    const crossing = this.flight("sleigh-cross", this.sleighTarget)
    if (!crossing) return this.endSleigh()

    crossing.finished.then(() => { if (crossing.playState === "finished") this.endSleigh() }, () => {})
  }

  endSleigh() {
    this.clock.sleigh = null
    this.element.classList.remove("is-sleighing")
    this.scheduleSleigh()
  }
}
