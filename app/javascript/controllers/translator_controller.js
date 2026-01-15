import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.currentLanguage = 'go'
    this.setupTabs()
    this.setupEventListeners()
  }

  setupTabs() {
    const tabButtons = document.querySelectorAll('.tab-btn')
    const tabs = document.querySelectorAll('.translation-tab')

    tabButtons.forEach(button => {
      button.addEventListener('click', (e) => {
        const targetTab = button.dataset.target
        const language = button.dataset.language

        // Update active tab button
        tabButtons.forEach(btn => btn.classList.remove('active'))
        button.classList.add('active')

        // Update active tab content
        tabs.forEach(tab => tab.classList.remove('active'))
        document.getElementById(targetTab).classList.add('active')

        this.currentLanguage = language
      })
    })
  }

  setupEventListeners() {
    // Translate buttons
    document.querySelectorAll('.translate-btn').forEach(btn => {
      btn.addEventListener('click', (e) => {
        const language = btn.dataset.language
        this.translate(language)
      })
    })

    // Clear buttons
    document.querySelectorAll('.clear-ruby').forEach(btn => {
      btn.addEventListener('click', () => this.clearRuby())
    })

    // Copy buttons
    document.querySelectorAll('.copy-output').forEach(btn => {
      btn.addEventListener('click', () => this.copyOutput())
    })

    // Keyboard shortcuts for all Ruby code editors
    document.querySelectorAll('.ruby-code').forEach(textarea => {
      textarea.addEventListener('keydown', (e) => {
        if ((e.ctrlKey || e.metaKey) && e.key === 'Enter') {
          e.preventDefault()
          const tab = textarea.closest('.translation-tab')
          const language = tab.dataset.language
          this.translate(language)
        }
      })
    })
  }

  translate(language) {
    const activeTab = document.querySelector(`.translation-tab.active[data-language="${language}"]`)
    if (!activeTab) return

    const rubyCode = activeTab.querySelector('.ruby-code').value.trim()
    const outputCode = activeTab.querySelector('.code-output code')
    const translateBtn = activeTab.querySelector('.translate-btn')
    const statusMessage = activeTab.querySelector('.status-message')

    if (!rubyCode) {
      this.showStatus(statusMessage, 'Please enter some Ruby code to translate', 'error')
      return
    }

    this.showStatus(statusMessage, 'Translating...', 'info')
    translateBtn.disabled = true

    fetch('/translations/translate', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': document.querySelector('meta[name="csrf-token"]').content
      },
      body: JSON.stringify({ 
        ruby_code: rubyCode,
        target_language: language
      })
    })
    .then(response => response.json())
    .then(data => {
      if (data.success) {
        outputCode.textContent = data.translated_code
        this.showStatus(statusMessage, 'Translation successful!', 'success')
      } else {
        this.showStatus(statusMessage, data.error || 'Translation failed', 'error')
        const errorPrefix = (language === 'python' || language === 'crystal') ? '# Error: ' : '// Error: '
        outputCode.textContent = errorPrefix + (data.error || 'Translation failed')
      }
    })
    .catch(error => {
      this.showStatus(statusMessage, 'Network error: ' + error.message, 'error')
      const errorPrefix = (language === 'python' || language === 'crystal') ? '# Error: ' : '// Error: '
      outputCode.textContent = errorPrefix + error.message
    })
    .finally(() => {
      translateBtn.disabled = false
    })
  }

  clearRuby() {
    const activeTab = document.querySelector('.translation-tab.active')
    if (!activeTab) return

    const rubyCode = activeTab.querySelector('.ruby-code')
    const statusMessage = activeTab.querySelector('.status-message')
    
    rubyCode.value = ''
    rubyCode.focus()
    this.showStatus(statusMessage, 'Ruby code cleared', 'info')
  }

  copyOutput() {
    const activeTab = document.querySelector('.translation-tab.active')
    if (!activeTab) return

    const outputCode = activeTab.querySelector('.code-output code')
    const statusMessage = activeTab.querySelector('.status-message')
    const language = activeTab.dataset.language
    
    const text = outputCode.textContent
    const emptyMessages = {
      'go': '// Translated Go code will appear here...',
      'python': '# Translated Python code will appear here...',
      'swift': '// Translated Swift code will appear here...',
      'crystal': '# Translated Crystal code will appear here...'
    }

    if (!text || text.trim() === emptyMessages[language]) {
      this.showStatus(statusMessage, `No ${language} code to copy`, 'error')
      return
    }

    const languageNames = {
      'go': 'Go',
      'python': 'Python',
      'swift': 'Swift',
      'crystal': 'Crystal'
    }
    
    navigator.clipboard.writeText(text).then(() => {
      this.showStatus(statusMessage, `${languageNames[language] || language} code copied to clipboard!`, 'success')
    }).catch(err => {
      this.showStatus(statusMessage, 'Failed to copy: ' + err.message, 'error')
    })
  }

  showStatus(statusElement, message, type = 'info') {
    if (!statusElement) return

    statusElement.textContent = message
    statusElement.className = `status-message ${type}`
    
    // Clear status after 5 seconds for success/info messages
    if (type !== 'error') {
      setTimeout(() => {
        statusElement.textContent = ''
        statusElement.className = 'status-message'
      }, 5000)
    }
  }
}
