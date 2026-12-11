import { Controller } from "@hotwired/stimulus"
import LiveController from "controllers/live_controller"

// Dragging items into a new order, with the mouse, a pen or a finger: the item follows the pointer and the others
// slide out of its way. By its grip; or, with `anywhere`, with the mouse from anywhere on it (a click still opens
// it). ↑ ↓ on a focused grip move it too. The new position is saved on the item's url.
export default class extends Controller {
  static targets = [ "item" ]
  static values = { anywhere: Boolean }

  connect() {
    this.mouseDown = this.mouseDown.bind(this)
    this.swallowClick = this.swallowClick.bind(this)
    if (this.anywhereValue) {
      this.element.addEventListener("pointerdown", this.mouseDown)
      this.element.addEventListener("click", this.swallowClick, true)
    }
  }

  disconnect() {
    this.element.removeEventListener("pointerdown", this.mouseDown)
    this.element.removeEventListener("click", this.swallowClick, true)
  }

  grab(event) {
    if (event.button) return
    event.preventDefault()
    event.stopPropagation()
    this.drag(this.itemFor(event.currentTarget), event)
  }

  key(event) {
    if (event.key !== "ArrowUp" && event.key !== "ArrowDown") return
    event.preventDefault()
    const item = this.itemFor(event.currentTarget)
    const up = event.key === "ArrowUp"
    let other = item
    do other = up ? other.previousElementSibling : other.nextElementSibling; while (other?.hidden)
    if (!other) return
    this.slide(() => item.parentElement.insertBefore(item, up ? other : other.nextElementSibling))
    this.save(item)
    event.currentTarget.focus()
  }

  // With the mouse from anywhere on an item: moving a few pixels starts a drag, a plain click opens it.
  mouseDown(event) {
    if (event.button || event.pointerType !== "mouse") return
    const item = this.itemFor(event.target)
    if (!item) return
    event.preventDefault()
    const wait = moved => {
      if (Math.hypot(moved.clientX - event.clientX, moved.clientY - event.clientY) < 5) return
      stop()
      this.dragged = true
      this.drag(item, event, () => setTimeout(() => { this.dragged = false }))
    }
    const stop = () => {
      removeEventListener("pointermove", wait)
      removeEventListener("pointerup", stop)
    }
    addEventListener("pointermove", wait)
    addEventListener("pointerup", stop)
  }

  // The click that ends a drag doesn't open the item.
  swallowClick(event) {
    if (!this.dragged) return
    event.preventDefault()
    event.stopPropagation()
    this.dragged = false
  }

  drag(item, event, done) {
    const list = item.parentElement
    const start = this.itemTargets.indexOf(item)
    const top = () => item.offsetParent.getBoundingClientRect().top + item.offsetTop
    const grab = event.clientY - top()
    item.classList.add("dragging")
    document.documentElement.classList.add("dragging-part")

    const move = moved => {
      const y = moved.clientY - item.offsetParent.getBoundingClientRect().top
      const next = this.itemTargets.find(other => other !== item && !other.hidden && y < other.offsetTop + other.offsetHeight / 2) || null
      if (next !== item.nextElementSibling && next !== item) this.slide(() => list.insertBefore(item, next))
      item.style.transform = `translateY(${moved.clientY - grab - top()}px)`
    }
    const end = () => {
      removeEventListener("pointermove", move)
      removeEventListener("pointerup", end)
      removeEventListener("pointercancel", end)
      item.classList.remove("dragging")
      document.documentElement.classList.remove("dragging-part")
      item.style.transform = ""
      if (this.itemTargets.indexOf(item) !== start) this.save(item)
      done?.()
    }
    // On the window: moving the item in the page drops its pointer capture.
    addEventListener("pointermove", move)
    addEventListener("pointerup", end)
    addEventListener("pointercancel", end)
  }

  // Moves items around inside `change`, sliding the others from where they were to their new places.
  slide(change) {
    const before = new Map(this.itemTargets.map(item => [ item, item.getBoundingClientRect().top ]))
    change()
    for (const [ item, top ] of before) {
      if (!item.isConnected || item.classList.contains("dragging")) continue
      item.style.transition = "none"
      item.style.transform = ""
      const dy = top - item.getBoundingClientRect().top
      if (dy) {
        item.style.transform = `translateY(${dy}px)`
        item.getBoundingClientRect()
      }
      item.style.transition = ""
      item.style.transform = ""
    }
  }

  save(item) {
    this.dispatch("moved")
    fetch(item.dataset.sortableUrl, {
      method: "PATCH",
      headers: { "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content, "X-Card-Tab": LiveController.tab },
      body: new URLSearchParams({ position: this.itemTargets.indexOf(item) + 1 })
    })
  }

  itemFor(element) {
    return this.itemTargets.find(item => item.contains(element))
  }
}
