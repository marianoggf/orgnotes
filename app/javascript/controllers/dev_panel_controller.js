import { Controller } from "@hotwired/stimulus"

// The development panel (decision 101): sends at once what the landscape shows by chance, through the controllers that
// show it. The hunt lends this page the hunter's toasts (decision 69) and sends the condor; the next page has none.
export default class extends Controller {
  static outlets = [ "landscape", "glider", "ride" ]
  static values = { shots: Array }

  condor() {
    this.landscapeOutlet.send()
  }

  hunt() {
    document.body.dataset.condorShots = JSON.stringify(this.shotsValue)
    this.landscapeOutlet.send()
  }

  star() {
    this.landscapeOutlet.shoot(true)
  }

  sleigh() {
    this.landscapeOutlet.sendSleigh()
  }

  glider() {
    this.gliderOutlet.send()
  }

  ride({ params: { car } }) {
    this.rideOutlets.find((ride) => ride.element.id === car)?.send()
  }
}
