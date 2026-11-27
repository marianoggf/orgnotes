import { Controller } from "@hotwired/stimulus"

// Which way the page slides (decision 30). A page says how deep it is (data-depth on the body: the list 0, a company
// 1, a card 2…): going deeper slides the page in, coming back slides it out. Anything else just changes page.
export default class extends Controller {
  // Kept until the page has loaded: a cached copy and then the fresh page can both render in one visit.
  prepare(event) {
    const from = document.body.dataset.depth, to = event.detail.newBody.dataset.depth
    if (from === undefined || to === undefined || from === to) return

    this.element.dataset.slide = Number(to) > Number(from) ? "in" : "out"
  }

  finish() {
    delete this.element.dataset.slide
  }
}
