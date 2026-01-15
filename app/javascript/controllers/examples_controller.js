import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["sidebar", "toggle", "floatingToggle"]

  connect() {
    // Get the sidebar element
    const sidebar = this.sidebarTarget || document.querySelector('.examples-sidebar')
    if (!sidebar) return

    // Check if sidebar should be visible (default: visible on larger screens)
    if (window.innerWidth > 1024) {
      sidebar.classList.add("visible")
    }
    this.updateFloatingButtonVisibility()
    this.updateContainerMargin()
    
    // Handle window resize
    this.handleResize = () => {
      this.updateContainerMargin()
      this.updateFloatingButtonVisibility()
    }
    window.addEventListener('resize', this.handleResize)
  }

  disconnect() {
    if (this.handleResize) {
      window.removeEventListener('resize', this.handleResize)
    }
  }

  toggle() {
    // Get the sidebar element
    const sidebar = this.sidebarTarget || document.querySelector('.examples-sidebar')
    if (!sidebar) return

    sidebar.classList.toggle("visible")
    this.updateFloatingButtonVisibility()
    this.updateContainerMargin()
  }

  updateContainerMargin() {
    const sidebar = this.sidebarTarget || document.querySelector('.examples-sidebar')
    const container = document.querySelector('.translator-container')
    
    if (!sidebar || !container) return

    // Add/remove class to container based on sidebar visibility
    if (sidebar.classList.contains("visible") && window.innerWidth >= 1024) {
      container.classList.add("sidebar-open")
    } else {
      container.classList.remove("sidebar-open")
    }
  }

  updateFloatingButtonVisibility() {
    const sidebar = this.sidebarTarget || document.querySelector('.examples-sidebar')
    if (!sidebar) return

    // Find the floating toggle button
    const floatingToggle = this.floatingToggleTarget || document.querySelector('.examples-floating-toggle')
    if (floatingToggle) {
      if (sidebar.classList.contains("visible")) {
        floatingToggle.style.display = "none"
      } else {
        floatingToggle.style.display = "flex"
      }
    }
  }

  loadExample(event) {
    const button = event.currentTarget
    const exampleCode = button.dataset.exampleCode
    
    if (!exampleCode) {
      console.error('No example code found in data attribute')
      return
    }

    // Decode the example code (it's escaped in the HTML)
    const decodedCode = this.decodeHtml(exampleCode)
    
    if (!decodedCode || decodedCode.trim().length === 0) {
      console.error('Decoded code is empty after processing')
      return
    }

    // Find the active tab's Ruby code editor
    const activeTab = document.querySelector('.translation-tab.active')
    if (!activeTab) {
      console.error('No active tab found')
      return
    }

    const rubyCodeEditor = activeTab.querySelector('.ruby-code')
    if (!rubyCodeEditor) {
      console.error('No Ruby code editor found')
      return
    }

    // Get the language from the active tab
    const language = activeTab.dataset.language
    if (!language) {
      console.error('No language found')
      return
    }

    // Load the example code
    rubyCodeEditor.value = decodedCode
    
    // Trigger multiple events to ensure the value is recognized
    rubyCodeEditor.dispatchEvent(new Event('input', { bubbles: true }))
    rubyCodeEditor.dispatchEvent(new Event('change', { bubbles: true }))
    rubyCodeEditor.focus()

    // Small delay to ensure the value is set, then trigger translation
    setTimeout(() => {
      // Verify the value was set - read it fresh from the textarea
      const currentValue = rubyCodeEditor.value
      if (!currentValue || currentValue.trim().length === 0) {
        console.error('Code was not set in textarea. Expected length:', decodedCode.length)
        // Try setting it again
        rubyCodeEditor.value = decodedCode
        return
      }

      // Click the translate button (most reliable - it reads from textarea)
      const translateBtn = activeTab.querySelector('.translate-btn')
      if (translateBtn) {
        // Ensure button is enabled
        translateBtn.disabled = false
        translateBtn.click()
      } else {
        // Fallback: Manually call the translate function via fetch
        this.manualTranslate(language, currentValue.trim(), activeTab)
      }
    }, 250)

    // Scroll to the code editor
    rubyCodeEditor.scrollIntoView({ behavior: 'smooth', block: 'nearest' })
  }

  decodeHtml(html) {
    if (!html) return ''
    
    // Create a temporary element to decode HTML entities
    const txt = document.createElement('textarea')
    txt.innerHTML = html
    let decoded = txt.value
    
    // Handle escape sequences that might be double-escaped
    decoded = decoded.replace(/\\n/g, '\n')
    decoded = decoded.replace(/\\t/g, '\t')
    decoded = decoded.replace(/\\r/g, '\r')
    decoded = decoded.replace(/\\"/g, '"')
    decoded = decoded.replace(/\\'/g, "'")
    decoded = decoded.replace(/\\\\/g, '\\')
    
    return decoded
  }

  manualTranslate(language, rubyCode, activeTab) {
    const outputCode = activeTab.querySelector('.code-output code')
    const statusMessage = activeTab.querySelector('.status-message')
    
    if (!outputCode || !statusMessage) return

    statusMessage.textContent = 'Translating...'
    statusMessage.className = 'status-message info'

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
        outputCode.className = `language-${language}`
        statusMessage.textContent = 'Translation successful!'
        statusMessage.className = 'status-message success'
        
        // Try to highlight if Prism is available
        if (typeof Prism !== 'undefined') {
          try {
            Prism.highlightElement(outputCode)
          } catch (e) {
            console.warn('Prism highlighting error:', e)
          }
        }
      } else {
        statusMessage.textContent = data.error || 'Translation failed'
        statusMessage.className = 'status-message error'
        const errorPrefix = (language === 'python' || language === 'crystal') ? '# Error: ' : '// Error: '
        outputCode.textContent = errorPrefix + (data.error || 'Translation failed')
        outputCode.className = `language-${language}`
      }
    })
    .catch(error => {
      statusMessage.textContent = 'Network error: ' + error.message
      statusMessage.className = 'status-message error'
      const errorPrefix = (language === 'python' || language === 'crystal') ? '# Error: ' : '// Error: '
      outputCode.textContent = errorPrefix + error.message
      outputCode.className = `language-${language}`
    })
  }
}
