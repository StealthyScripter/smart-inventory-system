import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["dialog", "frame"]

  follow(event) {
    const link = event.target.closest("a[href]")
    if (!link || event.defaultPrevented || event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return
    const url = new URL(link.href, location.href)
    if (url.origin !== location.origin) return
    if (this.dialogTarget.open && /^(Cancel|Back to)/i.test(link.textContent.trim())) {
      event.preventDefault()
      this.close()
      return
    }
    const formRoute = /^\/merchant\/(?:products\/(?:new|\d+\/edit)|contacts\/(?:new|\d+\/edit)|expenses\/(?:new|\d+\/edit)|purchase_orders\/new|shops\/\d+\/edit|account_settings\/edit|services\/(?:new|\d+\/edit))$/.test(url.pathname) || /^\/locations\/(?:new|\d+\/edit)$/.test(url.pathname)
    if (!formRoute) return
    event.preventDefault()
    this.returnFocus = link
    this.frameTarget.removeAttribute("src")
    this.frameTarget.innerHTML = '<p role="status">Loading form…</p>'
    this.frameTarget.src = url.href
    this.dialogTarget.showModal()
  }

  loaded() {
    // Existing POST/redirect and validation handling remain full Rails navigations.
    this.frameTarget.querySelectorAll("form, a").forEach(element => element.setAttribute("data-turbo-frame", "_top"))
    this.frameTarget.querySelector('input:not([type="hidden"]):not([type="submit"]), select, textarea')?.focus()
  }

  async validation(event) {
    const response = event.detail.fetchResponse
    if (!this.dialogTarget.open || !this.frameTarget.contains(event.target) || response.statusCode !== 422) return
    event.preventDefault()
    const document = new DOMParser().parseFromString(await response.response.clone().text(), "text/html")
    const content = document.querySelector("main")
    if (!content) return
    this.frameTarget.innerHTML = content.innerHTML
    this.loaded()
    const error = this.frameTarget.querySelector('[role="alert"], .alert')
    if (error) { error.tabIndex = -1; error.focus() }
  }

  close() {
    this.dialogTarget.close()
    this.returnFocus?.focus()
  }
}
