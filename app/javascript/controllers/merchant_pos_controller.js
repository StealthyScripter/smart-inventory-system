import { Controller } from "@hotwired/stimulus"
export default class extends Controller {
  static targets = ["lines", "total", "complete"]
  connect() { this.cart = new Map() }
  select(event) {
    const product = event.currentTarget.dataset
    if (product.price === "") return
    const current = this.cart.get(product.productId)
    this.cart.set(product.productId, { id: product.productId, name: product.name, price: Number(product.price), quantity: (current?.quantity || 0) + 1 })
    this.render()
  }
  change(event) {
    const row = this.cart.get(event.currentTarget.dataset.id)
    row.quantity = Math.max(1, Math.trunc(Number(event.currentTarget.value) || 1))
    this.render()
  }
  remove(event) { this.cart.delete(event.currentTarget.dataset.id); this.render() }
  search(event) {
    const query = event.currentTarget.value.toLowerCase().trim()
    this.element.querySelectorAll("[data-product-id]").forEach(button => { button.hidden = !button.dataset.search.includes(query) })
    this.element.querySelectorAll("[data-merchant-pos-category]").forEach(group => { group.hidden = !Array.from(group.querySelectorAll("[data-product-id]")).some(button => !button.hidden) })
  }
  render() {
    this.linesTarget.replaceChildren()
    let total = 0
    for (const row of this.cart.values()) {
      total += row.price * row.quantity
      const container = document.createElement("div")
      container.className = "merchant-pos-line"
      const title = document.createElement("strong"); title.textContent = row.name
      const detail = document.createElement("small"); detail.textContent = `${row.price.toFixed(2)} × ${row.quantity} = ${(row.price * row.quantity).toFixed(2)}`
      const id = document.createElement("input"); id.type = "hidden"; id.name = "items[][product_id]"; id.value = row.id
      const quantity = document.createElement("input"); quantity.type = "number"; quantity.name = "items[][quantity]"; quantity.value = row.quantity; quantity.min = 1; quantity.max = 2147483647; quantity.required = true; quantity.dataset.id = row.id; quantity.dataset.action = "change->merchant-pos#change"; quantity.setAttribute("aria-label", `Quantity for ${row.name}`)
      const remove = document.createElement("button"); remove.type = "button"; remove.textContent = "Remove"; remove.dataset.id = row.id; remove.dataset.action = "merchant-pos#remove"
      container.append(title, detail, id, quantity, remove); this.linesTarget.append(container)
    }
    this.totalTarget.textContent = total.toFixed(2)
    this.completeTarget.disabled = this.cart.size === 0
  }
}
