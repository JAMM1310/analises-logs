import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "token", "status", "submit"]

  static values = {
    uploadUrl: String,
    initialToken: String,
    initialFilename: String,
    initialSize: Number
  }

  connect() {
    if (this.initialTokenValue) {
      this.tokenTarget.value = this.initialTokenValue
      this.setStatus(this.initialFilenameValue, this.initialSizeValue)
      this.setSubmitState(true)
    } else {
      this.setSubmitState(false)
    }
  }

  async upload() {
    const file = this.inputTarget.files[0]
    if (!file) {
      this.tokenTarget.value = ""
      this.statusTarget.textContent = "Nenhum ficheiro carregado no servidor."
      this.setSubmitState(false)
      return
    }

    this.statusTarget.textContent = `A carregar ${file.name}...`
    this.setSubmitState(false)
    this.tokenTarget.value = ""

    const formData = new FormData()
    formData.append("analysis[log_file]", file)

    try {
      const response = await fetch(this.uploadUrlValue, {
        method: "POST",
        headers: {
          "X-CSRF-Token": this.csrfToken,
          "Accept": "application/json"
        },
        credentials: "same-origin",
        body: formData
      })

      const payload = await response.json()
      if (!response.ok) throw new Error(payload.error || "Falha ao carregar o ficheiro.")

      this.tokenTarget.value = payload.upload_token
      this.setStatus(payload.filename, payload.size)
      this.setSubmitState(true)
    } catch (error) {
      this.statusTarget.textContent = error.message
      this.setSubmitState(false)
    }
  }

  setStatus(filename, size) {
    const sizeLabel = size ? ` (${this.formatBytes(size)})` : ""
    this.statusTarget.textContent = `Ficheiro carregado: ${filename}${sizeLabel}`
  }

  setSubmitState(enabled) {
    this.submitTarget.disabled = !enabled
  }

  formatBytes(bytes) {
    if (bytes < 1024) return `${bytes} B`
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`
  }

  get csrfToken() {
    return document.querySelector('meta[name="csrf-token"]')?.content || ""
  }
}
