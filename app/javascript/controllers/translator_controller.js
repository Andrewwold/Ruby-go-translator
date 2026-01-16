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
        // Set the code content
        outputCode.textContent = data.translated_code
        // Update language class for syntax highlighting
        outputCode.className = `language-${language}`
        // Highlight the code
        this.highlightCode(outputCode)
        
        // Display validation results
        this.displayValidationResults(activeTab, data)
        
        // Update status message
        if (data.valid) {
          this.showStatus(statusMessage, 'Translation successful!', 'success')
        } else {
          this.showStatus(statusMessage, 'Translation completed with errors', 'warning')
        }
      } else {
        this.showStatus(statusMessage, data.error || 'Translation failed', 'error')
        const errorPrefix = (language === 'python' || language === 'crystal') ? '# Error: ' : '// Error: '
        outputCode.textContent = errorPrefix + (data.error || 'Translation failed')
        outputCode.className = `language-${language}`
        this.highlightCode(outputCode)
        
        // Display enhanced error if available
        if (data.enhanced_error) {
          this.displayEnhancedError(tab, data.enhanced_error, language)
        }
      }
    })
    .catch(error => {
      this.showStatus(statusMessage, 'Network error: ' + error.message, 'error')
      const errorPrefix = (language === 'python' || language === 'crystal') ? '# Error: ' : '// Error: '
      outputCode.textContent = errorPrefix + error.message
      outputCode.className = `language-${language}`
      this.highlightCode(outputCode)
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
    
    // Get plain text content (textContent gets text without HTML tags)
    const text = outputCode.textContent || outputCode.innerText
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

  highlightCode(codeElement) {
    // Use Prism.js to highlight the code
    if (typeof Prism !== 'undefined' && codeElement) {
      const preElement = codeElement.closest('pre')
      if (preElement) {
        // Remove old highlighting classes but keep language class
        const languageMatch = codeElement.className.match(/language-(\w+)/)
        const language = languageMatch ? languageMatch[1] : 'text'
        codeElement.className = `language-${language}`
        
        // Highlight the code
        try {
          Prism.highlightElement(codeElement)
          
          // Re-apply line numbers if needed
          if (preElement.classList.contains('line-numbers')) {
            // Remove old line numbers
            const oldLineNumbers = preElement.querySelector('.line-numbers-rows')
            if (oldLineNumbers) {
              oldLineNumbers.remove()
            }
            // Add line numbers
            if (Prism.plugins && Prism.plugins.lineNumbers) {
              Prism.plugins.lineNumbers.resize(preElement)
            }
          }
        } catch (e) {
          console.warn('Prism highlighting error:', e)
        }
      }
    }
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

  displayValidationResults(tab, data) {
    // Remove existing validation panels
    const existingPanel = tab.querySelector('.validation-panel')
    if (existingPanel) {
      existingPanel.remove()
    }

    // Only show validation panel if there are errors or warnings
    if ((data.errors && data.errors.length > 0) || (data.warnings && data.warnings.length > 0)) {
      const validationPanel = document.createElement('div')
      validationPanel.className = 'validation-panel'
      
      let html = '<div class="validation-header"><h3>Validation Results</h3></div>'
      
      // Enhanced Errors section
      if (data.enhanced_errors && data.enhanced_errors.length > 0) {
        html += '<div class="validation-section errors">'
        html += '<h4 class="validation-title error-title">❌ Errors</h4>'
        html += '<ul class="validation-list error-list">'
        data.enhanced_errors.forEach(enhancedError => {
          html += '<li class="error-item">'
          html += `<div class="error-message">${this.escapeHtml(enhancedError.message || enhancedError.original)}</div>`
          
          // Show line number if available
          if (enhancedError.line_number) {
            html += `<div class="error-location">📍 Line ${enhancedError.line_number}`
            if (enhancedError.column) {
              html += `, Column ${enhancedError.column}`
            }
            html += '</div>'
          }
          
          // Show suggestions if available
          if (enhancedError.suggestions && enhancedError.suggestions.length > 0) {
            html += '<div class="error-suggestions">'
            html += '<strong>💡 Suggestions:</strong>'
            html += '<ul class="suggestions-list">'
            enhancedError.suggestions.forEach(suggestion => {
              html += `<li>${this.escapeHtml(suggestion)}</li>`
            })
            html += '</ul></div>'
          }
          
          // Show documentation links if available
          if (enhancedError.documentation_links && enhancedError.documentation_links.length > 0) {
            html += '<div class="error-docs">'
            html += '<strong>📚 Documentation:</strong>'
            html += '<ul class="docs-list">'
            enhancedError.documentation_links.forEach(link => {
              html += `<li><a href="${this.escapeHtml(link.url)}" target="_blank" rel="noopener noreferrer">${this.escapeHtml(link.title)}</a></li>`
            })
            html += '</ul></div>'
          }
          
          html += '</li>'
        })
        html += '</ul></div>'
      } else if (data.errors && data.errors.length > 0) {
        // Fallback to simple errors if enhanced_errors not available
        html += '<div class="validation-section errors">'
        html += '<h4 class="validation-title error-title">❌ Errors</h4>'
        html += '<ul class="validation-list error-list">'
        data.errors.forEach(error => {
          html += `<li>${this.escapeHtml(error)}</li>`
        })
        html += '</ul></div>'
      }
      
      // Warnings section
      if (data.warnings && data.warnings.length > 0) {
        html += '<div class="validation-section warnings">'
        html += '<h4 class="validation-title warning-title">⚠️ Warnings</h4>'
        html += '<ul class="validation-list warning-list">'
        data.warnings.forEach(warning => {
          html += `<li>${this.escapeHtml(warning)}</li>`
        })
        html += '</ul></div>'
      }
      
      // Lint output section (if available)
      if (data.lint_output && data.lint_output.trim()) {
        html += '<div class="validation-section lint-output">'
        html += '<h4 class="validation-title">🔍 Linter Output</h4>'
        html += `<pre class="lint-output-content">${this.escapeHtml(data.lint_output)}</pre>`
        html += '</div>'
      }
      
      validationPanel.innerHTML = html
      
      // Insert after the output panel
      const outputPanel = tab.querySelector('.output-panel')
      if (outputPanel) {
        outputPanel.parentNode.insertBefore(validationPanel, outputPanel.nextSibling)
      }
    }
  }

  displayEnhancedError(tab, enhancedError, language) {
    // Remove existing error panels
    const existingPanel = tab.querySelector('.error-panel')
    if (existingPanel) {
      existingPanel.remove()
    }

    const errorPanel = document.createElement('div')
    errorPanel.className = 'error-panel validation-panel'
    
    let html = '<div class="validation-header"><h3>Error Details</h3></div>'
    html += '<div class="validation-section errors">'
    html += '<div class="error-item">'
    html += `<div class="error-message">${this.escapeHtml(enhancedError.message || enhancedError.original)}</div>`
    
    // Show line number if available
    if (enhancedError.line_number) {
      html += `<div class="error-location">📍 Line ${enhancedError.line_number}`
      if (enhancedError.column) {
        html += `, Column ${enhancedError.column}`
      }
      html += '</div>'
    }
    
    // Show suggestions if available
    if (enhancedError.suggestions && enhancedError.suggestions.length > 0) {
      html += '<div class="error-suggestions">'
      html += '<strong>💡 Suggestions:</strong>'
      html += '<ul class="suggestions-list">'
      enhancedError.suggestions.forEach(suggestion => {
        html += `<li>${this.escapeHtml(suggestion)}</li>`
      })
      html += '</ul></div>'
    }
    
    // Show documentation links if available
    if (enhancedError.documentation_links && enhancedError.documentation_links.length > 0) {
      html += '<div class="error-docs">'
      html += '<strong>📚 Documentation:</strong>'
      html += '<ul class="docs-list">'
      enhancedError.documentation_links.forEach(link => {
        html += `<li><a href="${this.escapeHtml(link.url)}" target="_blank" rel="noopener noreferrer">${this.escapeHtml(link.title)}</a></li>`
      })
      html += '</ul></div>'
    }
    
    html += '</div></div>'
    errorPanel.innerHTML = html
    
    // Insert after the output panel
    const outputPanel = tab.querySelector('.output-panel')
    if (outputPanel) {
      outputPanel.parentNode.insertBefore(errorPanel, outputPanel.nextSibling)
    }
  }

  escapeHtml(text) {
    const div = document.createElement('div')
    div.textContent = text
    return div.innerHTML
  }
}
