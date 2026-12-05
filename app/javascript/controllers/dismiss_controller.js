import { Controller } from "@hotwired/stimulus"

// A note whose × keeps it away for some days in this browser: a cookie the server reads before showing it again.
export default class extends Controller {
  static values = { cookie: String, days: Number }

  remember() {
    document.cookie = `${this.cookieValue}=1; max-age=${this.daysValue * 86400}; path=/; samesite=lax`
  }
}
