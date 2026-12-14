import { Controller } from "@hotwired/stimulus"

// Gives the focus to its element as soon as it appears. Meant for what Turbo puts in the place
// of the element that had the focus, so that the keyboard does not start again from the page top.
// The element needs tabindex="-1" to take the focus without joining the tab order.
export default class extends Controller {
  connect() {
    this.element.focus()
  }
}
