import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["results", "error"]

  static values = {
    key: { type: String, default: "scroll-restore" }
  }

  connect() {
    const savedPosition = window.sessionStorage.getItem(this.storageKey)

    if (this.hasResultsTarget) {
      window.sessionStorage.removeItem(this.storageKey)

      requestAnimationFrame(() => {
        this.resultsTarget.scrollIntoView({ behavior: "smooth", block: "start" })
      })
      return
    }

    if (!savedPosition) return

    window.sessionStorage.removeItem(this.storageKey)

    requestAnimationFrame(() => {
      window.scrollTo(0, Number(savedPosition))
    })
  }

  save() {
    window.sessionStorage.setItem(this.storageKey, String(window.scrollY))
  }

  get storageKey() {
    return `${this.keyValue}:${window.location.pathname}`
  }
}
