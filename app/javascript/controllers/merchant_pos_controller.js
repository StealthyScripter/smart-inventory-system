import { Controller } from "@hotwired/stimulus"
export default class extends Controller {
  static targets = ["lines", "total", "complete", "register", "location", "search", "lookup", "lookupResults", "payment", "method", "tendered", "change", "error", "registerDialog", "registerFrame"]
  connect() { this.cart = new Map(); this.categoryId = ""; this.query = ""; this.register() }
  register() {
    if (this.hasRegisterTarget) this.locationTarget.value = this.registerTarget.selectedOptions[0].dataset.locationId
    this.element.querySelectorAll("[data-product-id]").forEach(button => {
      button.querySelector("[data-stock-display]").textContent = this.available(button)
      button.disabled = this.available(button) <= 0 || button.dataset.price === ""
    })
    this.render()
  }
  available(button) { return this.hasLocationTarget ? Number(JSON.parse(button.dataset.stock)[this.locationTarget.value] || 0) : 0 }
  select(event) {
    const button = event.currentTarget, product = button.dataset
    if (!this.hasLocationTarget || product.price === "") return
    const current = this.cart.get(product.productId), quantity = (current?.quantity || 0) + 1
    if (quantity > this.available(button)) { this.feedback("Insufficient available stock at this register."); return }
    this.cart.set(product.productId, { id: product.productId, name: product.name, price: Math.round(Number(product.price) * 100), quantity })
    this.render()
  }
  feedback(message) { this.errorTarget.textContent = message; if (!this.paymentTarget.open) this.paymentTarget.showModal() }
  change(event) {
    const row = this.cart.get(event.currentTarget.dataset.id)
    row.quantity = Math.max(1, Math.trunc(Number(event.currentTarget.value) || 1)); this.render()
  }
  remove(event) { this.cart.delete(event.currentTarget.dataset.id); this.render() }
  clear() { this.cart.clear(); this.render() }
  toggleSearch() { this.searchTarget.open = !this.searchTarget.open; if (this.searchTarget.open) this.searchTarget.querySelector("input").focus() }
  category(event) { this.categoryId = event.currentTarget.dataset.category; this.element.querySelectorAll(".poscats button").forEach(b => b.classList.toggle("active", b === event.currentTarget)); this.filter() }
  search(event) { this.query = event.currentTarget.value.toLowerCase().trim(); this.filter() }
  filter() { this.element.querySelectorAll("[data-product-id]").forEach(b => { b.hidden = !b.dataset.search.includes(this.query) || (this.categoryId !== "" && b.dataset.category !== this.categoryId) }) }
  lookup() { this.lookupSearch({currentTarget: {value: ""}}); this.lookupTarget.showModal() }
  lookupSearch(event) {
    const table = document.createElement("table"), head = document.createElement("thead"), header = document.createElement("tr")
    for (const label of ["Product", "SKU", "Available", "Price"]) { const th = document.createElement("th"); th.textContent = label; header.append(th) }
    head.append(header); table.append(head); const body = document.createElement("tbody")
    this.element.querySelectorAll("[data-product-id]").forEach(button => { if (!button.dataset.search.includes(event.currentTarget.value.toLowerCase())) return; const row = document.createElement("tr"); for (const value of [button.dataset.name, button.dataset.sku, this.available(button), button.dataset.price]) { const cell = document.createElement("td"); cell.textContent = value; row.append(cell) }; body.append(row) })
    table.append(body); this.lookupResultsTarget.replaceChildren(table)
  }
  payment() { if (!this.cart.size || !this.hasLocationTarget) return; this.errorTarget.textContent = ""; this.paymentMethod(); this.paymentTarget.showModal() }
  paymentMethod() { this.tenderedTarget.value = (this.amount / 100).toFixed(2); this.tenderedTarget.readOnly = this.methodTarget.value !== "cash"; this.changeDue() }
  changeDue() { const change = Math.round(Number(this.tenderedTarget.value || 0) * 100) - this.amount; this.changeTarget.textContent = `Change due: ${(Math.max(0, change) / 100).toFixed(2)}` }
  openRegisterForm(event) { event.preventDefault(); this.registerFrameTarget.src = event.currentTarget.href; this.registerDialogTarget.showModal() }
  dismiss(event) { event?.preventDefault(); this.element.querySelectorAll("dialog[open]").forEach(d => d.close()) }
  submit(event) {
    const tendered = Math.round(Number(this.tenderedTarget.value || 0) * 100)
    if (!this.cart.size || !this.hasLocationTarget || tendered < this.amount || (this.methodTarget.value !== "cash" && tendered !== this.amount)) { event.preventDefault(); this.feedback("Check the products and payment received.") }
  }
  render() {
    this.linesTarget.replaceChildren(); this.amount = 0
    if (!this.cart.size) { const empty = document.createElement("div"); empty.className = "empty"; empty.textContent = "Select products to start a sale."; this.linesTarget.append(empty) }
    for (const row of this.cart.values()) {
      this.amount += row.price * row.quantity
      const container = document.createElement("div"); container.className = "merchant-pos-line"
      const title = document.createElement("strong"); title.textContent = row.name
      const detail = document.createElement("small"); detail.textContent = ((row.price * row.quantity) / 100).toFixed(2)
      const id = document.createElement("input"); id.type = "hidden"; id.name = "items[][product_id]"; id.value = row.id
      const quantity = document.createElement("input"); quantity.type = "number"; quantity.name = "items[][quantity]"; quantity.value = row.quantity; quantity.min = 1; quantity.max = 2147483647; quantity.required = true; quantity.dataset.id = row.id; quantity.dataset.action = "change->merchant-pos#change"; quantity.setAttribute("aria-label", `Quantity for ${row.name}`)
      const remove = document.createElement("button"); remove.type = "button"; remove.textContent = "Remove"; remove.dataset.id = row.id; remove.dataset.action = "merchant-pos#remove"
      container.append(title, id, quantity, detail, remove); this.linesTarget.append(container)
    }
    this.totalTarget.textContent = (this.amount / 100).toFixed(2)
    this.completeTarget.disabled = this.cart.size === 0 || !this.hasLocationTarget
  }
}
