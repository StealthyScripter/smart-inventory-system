import { Controller } from "@hotwired/stimulus"
export default class extends Controller {
  connect() {
    this.reposition = () => { if (this.element.open) this.place() }
    this.outside = event => { if (!this.element.contains(event.target)) this.element.open = false }
    this.escape = event => { if (event.key === "Escape" && this.element.open) { this.element.open = false; this.element.querySelector("summary").focus() } }
    document.addEventListener("scroll", this.reposition, true)
    window.addEventListener("resize", this.reposition)
    document.addEventListener("click", this.outside)
    document.addEventListener("keydown", this.escape)
  }
  disconnect() {
    document.removeEventListener("scroll", this.reposition, true)
    window.removeEventListener("resize", this.reposition)
    document.removeEventListener("click", this.outside)
    document.removeEventListener("keydown", this.escape)
  }
  place() {
    if (!this.element.open) return
    const panel = this.element.querySelector(":scope > div"), anchor = this.element.querySelector("summary").getBoundingClientRect()
    panel.style.position = "fixed"
    panel.style.right = "auto"
    panel.style.width = "max-content"
    panel.style.maxWidth = `${window.innerWidth - 24}px`
    const bounds = panel.getBoundingClientRect()
    panel.style.left = `${Math.max(12, Math.min(anchor.right - bounds.width, window.innerWidth - bounds.width - 12))}px`
    panel.style.top = `${anchor.bottom + bounds.height + 6 < window.innerHeight - 12 ? anchor.bottom + 6 : Math.max(12, anchor.top - bounds.height - 6)}px`
  }
}
