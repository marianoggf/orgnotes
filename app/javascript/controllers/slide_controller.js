import { Controller } from "@hotwired/stimulus"

// Which way the page slides (decision 30). A page says how deep it is (data-depth on the body: the list 0, a company
// 1, a card 2…) and, among pages as deep, its place (data-order). Going deeper or further along slides forward,
// coming back slides back, and anything else just changes page.
export default class extends Controller {
  // Kept until the page has loaded: a cached copy and then the fresh page can both render in one visit.
  prepare(event) {
    const direction = this.#direction(document.body.dataset, event.detail.newBody.dataset)
    if (direction) this.element.dataset.slide = direction
  }

  finish() {
    delete this.element.dataset.slide
  }

  #direction(from, to) {
    const step = this.#compare(from.depth, to.depth) || (from.depth === to.depth && this.#compare(from.order, to.order))
    if (step) return step > 0 ? "forward" : "back"
  }

  #compare(from, to) {
    if (from === undefined || to === undefined) return 0
    return Math.sign(Number(to) - Number(from))
  }
}
