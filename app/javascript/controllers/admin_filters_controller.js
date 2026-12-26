import { Controller } from "@hotwired/stimulus"

// Submits an admin filter form. Typing waits for a pause; a select or a
// checkbox submits at once.
export default class extends Controller {
  disconnect() {
    clearTimeout(this.timer)
  }

  submitLater() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.submit(), 300)
  }

  submit() {
    clearTimeout(this.timer)
    this.element.requestSubmit()
  }
}
