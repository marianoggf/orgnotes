import { Controller } from "@hotwired/stimulus"

// Which way the page slides (decision 30). A page says how deep it is (data-depth on the body: the list 0, a company
// 1, a card 2…) and, among pages as deep, its place (data-order). Going deeper or coming back slides the page in or
// out; moving among pages as deep slides only what they mark as their item (.slide-item), to the next or the
// previous. Anything else just changes page.
export default class extends Controller {
  // Kept until the page has loaded: a cached copy and then the fresh page can both render in one visit.
  prepare(event) {
    const slide = this.#slide(document.body.dataset, event.detail.newBody.dataset)
    if (slide) this.element.dataset.slide = slide
  }

  finish() {
    delete this.element.dataset.slide
  }

  #slide(from, to) {
    const depth = this.#compare(from.depth, to.depth)
    if (depth) return depth > 0 ? "in" : "out"

    const order = from.depth === to.depth && this.#compare(from.order, to.order)
    if (order) return order > 0 ? "next" : "previous"
  }

  #compare(from, to) {
    if (from === undefined || to === undefined) return 0
    return Math.sign(Number(to) - Number(from))
  }
}
