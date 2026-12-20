import { Controller } from "@hotwired/stimulus"

// Which way the page slides (decision 32). A page says how deep it is (data-depth on the body: the list 0, a company
// 1, a card 2…): going deeper slides the page in, coming back slides it out. Anything else just changes page.
export default class extends Controller {
  visit() {
    this.rendered = false
  }

  // A visit's first render says which way it slides. Its way is kept until the page has loaded: a cached copy and then
  // the fresh page can both render in one visit, under the one slide. A visit of its own to the same depth doesn't
  // slide: Turbo follows a redirect (a card opens on its draft) with another visit that draws the page again, and it
  // slid in a second time.
  prepare(event) {
    if (this.rendered) return
    this.rendered = true

    const from = document.body.dataset.depth, to = event.detail.newBody.dataset.depth
    if (from === undefined || to === undefined || from === to) return this.finish()

    this.element.dataset.slide = Number(to) > Number(from) ? "in" : "out"
  }

  finish() {
    delete this.element.dataset.slide
  }
}
