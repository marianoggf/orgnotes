import { Controller } from "@hotwired/stimulus"

// Loads an uploaded video or audio again once it is on the page. Turbo builds the page it renders in a document of its
// own, where a video's src can't load, and the video doesn't try again when it is moved into the page: it stays a grey
// box until the page is reloaded.
export default class extends Controller {
  connect() {
    if (this.element.error) this.element.load()
    else this.element.addEventListener("error", () => this.element.load(), { once: true })
  }
}
