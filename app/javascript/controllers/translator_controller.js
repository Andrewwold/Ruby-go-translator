import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["rubyCode", "goCode", "translateBtn", "statusMessage"]

  connect() {
    // Set up event listeners
    this.translateBtn = document.getElementById('translate-btn')
    this.rubyCode = document.getElementById('ruby-code')
    this.goCode = document.getElementById('go-code')
    this.statusMessage = document.getElementById('status-message')
    this.clearRubyBtn = document.getElementById('clear-ruby')
    this.copyGoBtn = document.getElementById('copy-go')

    if (this.translateBtn) {
      this.translateBtn.addEventListener('click', () => this.translate())
    }

    if (this.clearRubyBtn) {
      this.clearRubyBtn.addEventListener('click', () => this.clearRuby())
    }

    if (this.copyGoBtn) {
      this.copyGoBtn.addEventListener('click', () => this.copyGo())
    }

    // Allow Ctrl+Enter or Cmd+Enter to translate
    if (this.rubyCode) {
      this.rubyCode.addEventListener('keydown', (e) => {
        if ((e.ctrlKey || e.metaKey) && e.key === 'Enter') {
          e.preventDefault()
          this.translate()
        }
      })
    }
  }

  translate() {
    const rubyCode = this.rubyCode.value.trim()

    if (!rubyCode) {
      this.showStatus('Please enter some Ruby code to translate', 'error')
      return
    }

    this.showStatus('Translating...', 'info')
    this.translateBtn.disabled = true

    fetch('/translations/translate', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': document.querySelector('meta[name="csrf-token"]').content
      },
      body: JSON.stringify({ ruby_code: rubyCode })
    })
    .then(response => response.json())
    .then(data => {
      if (data.success) {
        this.goCode.textContent = data.go_code
        this.showStatus('Translation successful!', 'success')
      } else {
        this.showStatus(data.error || 'Translation failed', 'error')
        this.goCode.textContent = '// Error: ' + (data.error || 'Translation failed')
      }
    })
    .catch(error => {
      this.showStatus('Network error: ' + error.message, 'error')
      this.goCode.textContent = '// Error: ' + error.message
    })
    .finally(() => {
      this.translateBtn.disabled = false
    })
  }

  clearRuby() {
    this.rubyCode.value = ''
    this.rubyCode.focus()
    this.showStatus('Ruby code cleared', 'info')
  }

  copyGo() {
    const text = this.goCode.textContent
    if (!text || text.trim() === '// Translated Go code will appear here...') {
      this.showStatus('No Go code to copy', 'error')
      return
    }

    navigator.clipboard.writeText(text).then(() => {
      this.showStatus('Go code copied to clipboard!', 'success')
    }).catch(err => {
      this.showStatus('Failed to copy: ' + err.message, 'error')
    })
  }

  showStatus(message, type = 'info') {
    this.statusMessage.textContent = message
    this.statusMessage.className = `status-message ${type}`
    
    // Clear status after 5 seconds for success/info messages
    if (type !== 'error') {
      setTimeout(() => {
        this.statusMessage.textContent = ''
        this.statusMessage.className = 'status-message'
      }, 5000)
    }
  }
}
