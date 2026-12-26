import { Controller } from "@hotwired/stimulus"
export default class extends Controller {
  static targets = ["product", "quantity", "total"]
  select(event) {
    this.productTarget.value = event.currentTarget.dataset.productId
    this.recalculate()
  }
  recalculate() {
    const button = Array.from(this.element.querySelectorAll("[data-product-id]")).find(item => item.dataset.productId === this.productTarget.value)
    this.element.querySelectorAll("[data-product-id]").forEach(item => item.classList.toggle("is-selected", item === button))
    const price = Number(button?.dataset.price || 0)
    const quantity = Number(this.quantityTarget.value || 0)
    this.totalTarget.textContent = Number.isFinite(price * quantity) ? (price * quantity).toFixed(2) : "—"
  }
}
