import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["dialog", "title", "unit", "ranges", "low", "high", "source", "confirmed"]

  open(event) {
    this.row = event.currentTarget.closest("[data-label]")
    const units = JSON.parse(this.row.dataset.units)
    this.titleTarget.textContent = this.row.dataset.label
    this.unitTarget.replaceChildren(...units.map(unit => new Option(unit, unit)))
    this.unitTarget.value = this.field("unit").value
    if (!this.unitTarget.value) this.unitTarget.value = units[0]
    if (this.hasRangesTarget) {
      this.rangesTarget.hidden = this.row.dataset.numeric !== "true"
      this.lowTarget.value = this.field("low").value
      this.highTarget.value = this.field("high").value
      this.sourceTarget.value = this.field("range_source").value
      this.confirmedTarget.checked = this.field("range_confirmed").value === "1"
    }
    this.dialogTarget.showModal()
  }

  apply(event) {
    event.preventDefault()
    if (!this.unitTarget.reportValidity()) return
    if (this.hasRangesTarget && !this.rangesTarget.hidden) {
      for (const name of ["low", "high", "source"]) {
        if (!this[`${name}Target`].reportValidity()) return
      }
      this.field("low").value = this.lowTarget.value
      this.field("high").value = this.highTarget.value
      this.field("range_source").value = this.sourceTarget.value
      this.field("range_confirmed").value = this.confirmedTarget.checked ? "1" : "0"
    }
    this.field("unit").value = this.unitTarget.value
    const label = this.row.querySelector(".recording-unit")
    label.textContent = this.unitTarget.value
    label.hidden = this.unitTarget.value === this.row.dataset.canonicalUnit
    this.close()
  }

  close() {
    this.dialogTarget.close()
  }

  field(name) {
    return this.row.querySelector(`input[name$="[${name}]"]`)
  }
}
