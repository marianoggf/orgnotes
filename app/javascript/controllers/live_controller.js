import { Controller } from "@hotwired/stimulus"
import { cable } from "@hotwired/turbo-rails"

// A card's form, edited by everyone who has it open at once (decision 129). What the others save comes in over the card's
// stream (Topic#show_editors), but what this tab sent itself, which it shows already. Who else is in shows in the top
// row, and the part someone else writes in is closed, greyed out with their name, until a few seconds after they
// stop. All of it is said over the card's channel (CardEditorsChannel), and kept by no one but the tabs open.
const tab = crypto.randomUUID()

export default class extends Controller {
  static targets = [ "editors" ]
  static values = { topic: Number, me: Number, typing: String }
  static HELLO = 20_000
  static GONE = 50_000
  static WRITING = 1_500
  static RELEASE = 4_000

  // Who this tab is, sent with every request it makes, so what it changed isn't shown to it twice.
  static get tab() {
    return tab
  }

  // Joining takes a moment: a form gone meanwhile, or gone and back, leaves the channel it was joining.
  async connect() {
    this.tabs = new Map()
    const joining = this.joining = {}
    const subscription = await cable.subscribeTo({ channel: "CardEditorsChannel", topic_id: this.topicValue, tab }, {
      connected: () => this.subscription?.perform("here"),
      received: data => this.received(data)
    })
    if (this.joining !== joining) return subscription.unsubscribe()
    this.subscription = subscription
    this.hello = setInterval(() => this.greet(), this.constructor.HELLO)
  }

  disconnect() {
    this.joining = null
    clearInterval(this.hello)
    clearTimeout(this.release)
    this.subscription?.unsubscribe()
    this.subscription = null
  }

  // Every so often it says it's still there, and forgets the tabs not heard of for a while, gone without a word.
  greet() {
    this.subscription?.perform("here")
    const gone = Date.now() - this.constructor.GONE
    for (const [ other, editor ] of this.tabs) if (editor.seen < gone) this.tabs.delete(other)
    this.show()
  }

  // Writing in a part, or the title, tells the others, now and then while it goes on.
  typed(event) {
    const part = event.target.closest("form.part, #topic_title")
    if (!part) return
    const now = Date.now()
    if (this.writing?.part === part.id && now - this.writing.at < this.constructor.WRITING) return
    this.writing = { part: part.id, at: now }
    this.subscription?.perform("typing", { part: part.id })
  }

  // What this tab sent comes back to it too: it's left out. Whatever else comes in may draw again a part being written
  // in, which is closed again after.
  render(event) {
    if (event.target.dataset.tab === tab) return event.preventDefault()

    const render = event.detail.render
    event.detail.render = async stream => {
      await render(stream)
      this.lock()
    }
  }

  sign(event) {
    event.detail.fetchOptions.headers["X-Card-Tab"] = tab
  }

  received({ event, tab: from, user, name, avatar, part }) {
    if (from === tab) return

    if (event === "left") {
      this.tabs.delete(from)
    } else {
      const known = this.tabs.has(from)
      const editor = { ...this.tabs.get(from), user, name, avatar, seen: Date.now() }
      if (event === "typing") Object.assign(editor, { part, until: Date.now() + this.constructor.RELEASE })
      this.tabs.set(from, editor)
      if (!known && event === "here") this.subscription?.perform("here")
    }
    this.show()
  }

  show() {
    const avatars = new Map()
    for (const editor of this.tabs.values()) if (editor.user !== this.meValue) avatars.set(editor.user, editor.avatar)
    this.editorsTarget.innerHTML = [ ...avatars.values() ].join("")
    this.lock()
  }

  // Each part someone else is writing in is closed, and opens again once they've stopped for a few seconds.
  lock() {
    const now = Date.now()
    const writing = new Map()
    for (const editor of this.tabs.values()) if (editor.until > now) writing.set(editor.part, editor)

    for (const part of this.element.querySelectorAll("[data-locked]")) {
      if (writing.has(part.id)) continue
      part.inert = false
      delete part.dataset.locked
    }
    for (const [ id, editor ] of writing) {
      const part = document.getElementById(id)
      if (!part) continue
      part.inert = true
      part.dataset.locked = this.typingValue.replace("%{name}", editor.name)
    }

    clearTimeout(this.release)
    const next = Math.min(...[ ...writing.values() ].map(editor => editor.until))
    if (Number.isFinite(next)) this.release = setTimeout(() => this.lock(), next - now)
  }
}
