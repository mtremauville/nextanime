import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

const SWIPE_DISTANCE = 100 // px a card must travel to count as a decision
const TILT_DIVIDER = 20 // px of travel per degree of tilt
const DRAGGING_CLASS = "na-swipe-deck__slot--dragging"

// Swipes the cards of the deck. `position` is the card on screen, from 1, and `offset`
// the cards of the session already swiped when the page loaded: the server gets the
// position in the whole session.
// Each decision hides the current card, shows the next one and records the
// swipe; the server answers with a Turbo Stream that redraws the progress.
export default class extends Controller {
  static targets = [ "slot", "stack", "announcement" ]
  static values = {
    url: String,
    total: Number,
    offset: { type: Number, default: 0 },
    position: { type: Number, default: 1 }
  }
  static keyActions = { ArrowLeft: "pass", ArrowRight: "like" }

  dragOrigin = null
  dragDistance = 0

  like() {
    this.decide(true)
  }

  pass() {
    this.decide(false)
  }

  keydown(event) {
    const action = this.constructor.keyActions[event.key]
    if (!action || this.keepsKeyboard(event)) return

    event.preventDefault()
    this[action]()
  }

  // The arrows belong to form fields and dialogs, and Alt + arrow is the browser history.
  keepsKeyboard(event) {
    const modified = event.altKey || event.ctrlKey || event.metaKey || event.shiftKey
    return modified || event.target.closest("input, select, textarea, dialog, [contenteditable]") !== null
  }

  dragStart(event) {
    if (event.button !== 0 || !this.currentSlot) return

    this.dragOrigin = event.clientX
    this.dragDistance = 0
    this.currentSlot.classList.add(DRAGGING_CLASS)
    this.stackTarget.setPointerCapture(event.pointerId)
  }

  dragMove(event) {
    if (this.dragOrigin === null) return

    this.dragDistance = event.clientX - this.dragOrigin
    const tilt = this.dragDistance / TILT_DIVIDER
    this.currentSlot.style.transform = `translateX(${this.dragDistance}px) rotate(${tilt}deg)`
  }

  dragEnd() {
    if (this.dragOrigin === null) return

    const distance = this.dragDistance
    this.dragCancel()
    if (Math.abs(distance) >= SWIPE_DISTANCE) this.decide(distance > 0)
  }

  dragCancel() {
    if (this.dragOrigin === null) return

    this.dragOrigin = null
    this.currentSlot.classList.remove(DRAGGING_CLASS)
    this.currentSlot.style.transform = ""
  }

  decide(liked) {
    const slot = this.currentSlot
    if (!slot) return

    this.positionValue += 1
    slot.hidden = true
    this.showCurrentSlot()
    this.record(slot.dataset.titleId, liked)
  }

  showCurrentSlot() {
    const slot = this.currentSlot
    if (!slot) return

    slot.hidden = false
    this.announce(slot)
  }

  // The live region is read by screen readers when its text changes.
  announce(slot) {
    this.announcementTarget.textContent = slot.dataset.announcement
  }

  async record(titleId, liked) {
    const response = await fetch(this.urlValue, {
      method: "POST",
      headers: { "X-CSRF-Token": this.csrfToken, "Accept": "text/vnd.turbo-stream.html" },
      body: new URLSearchParams({
        title_id: titleId,
        liked: liked,
        position: this.offsetValue + this.positionValue,
        total: this.totalValue
      })
    })

    if (response.ok) Turbo.renderStreamMessage(await response.text())
  }

  get currentSlot() {
    return this.slotTargets[this.positionValue - 1]
  }

  get csrfToken() {
    return document.querySelector("meta[name='csrf-token']")?.content
  }
}
