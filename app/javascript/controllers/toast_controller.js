import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    delay: { type: Number, default: 5000 },
    hiddenClass: { type: String, default: "pointer-events-none opacity-0 translate-y-4" }
  }

  connect() {
    requestAnimationFrame(() => {
      this.element.classList.remove(...this.hiddenClasses)
    })

    this.timeout = window.setTimeout(() => {
      this.dismiss()
    }, this.delayValue)
  }

  disconnect() {
    if (this.timeout) window.clearTimeout(this.timeout)
  }

  dismiss() {
    if (this.timeout) window.clearTimeout(this.timeout)

    this.element.classList.add(...this.hiddenClasses)

    window.setTimeout(() => {
      this.element.remove()
    }, 300)
  }

  get hiddenClasses() {
    return this.hiddenClassValue.split(" ").filter(Boolean)
  }
}
