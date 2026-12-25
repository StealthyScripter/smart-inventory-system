import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  toggle(event) {
    const expanded = event.currentTarget.getAttribute("aria-expanded") !== "true"
    event.currentTarget.setAttribute("aria-expanded", String(expanded))
    this.element.dataset.expanded = String(expanded)
  }
}
