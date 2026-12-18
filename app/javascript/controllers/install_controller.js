import { Controller } from "@hotwired/stimulus"

// "Descargar la app", in the avatar's menu (decision 133). A phone's browser offers to install the app once per page
// load, and only while it isn't installed: the offer is kept here, on the page's root, which stays as Turbo changes
// pages, and the item shows while there's one. Pressing it opens the browser's own dialog, which uses the offer up:
// the browser sends another if the dialog is turned down.
export default class extends Controller {
  static targets = [ "item" ]

  keep(event) {
    event.preventDefault()
    this.offer = event
    this.refresh()
  }

  forget() {
    this.offer = null
    this.refresh()
  }

  prompt() {
    const offer = this.offer
    this.forget()
    offer?.prompt()
  }

  itemTargetConnected() {
    this.refresh()
  }

  // Only on a phone: a computer's browser offers it too.
  refresh() {
    const offered = Boolean(this.offer) && /Android/.test(navigator.userAgent)
    this.itemTargets.forEach(item => item.hidden = !offered)
  }
}
