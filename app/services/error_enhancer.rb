# Error Enhancer Service
# Enhances error messages with line numbers, suggestions, and documentation links

class ErrorEnhancer
  DOCUMENTATION_LINKS = {
    'go' => {
      base: 'https://go.dev/doc/',
      syntax: 'https://go.dev/ref/spec',
      packages: 'https://pkg.go.dev/',
      errors: 'https://go.dev/blog/error-handling-and-go'
    },
    'python' => {
      base: 'https://docs.python.org/3/',
      syntax: 'https://docs.python.org/3/reference/',
      errors: 'https://docs.python.org/3/tutorial/errors.html',
      pep8: 'https://pep8.org/'
    },
    'swift' => {
      base: 'https://docs.swift.org/swift-book/',
      syntax: 'https://docs.swift.org/swift-book/LanguageGuide/TheBasics.html',
      errors: 'https://docs.swift.org/swift-book/LanguageGuide/ErrorHandling.html',
      api: 'https://developer.apple.com/documentation/swift'
    },
    'crystal' => {
      base: 'https://crystal-lang.org/reference/',
      syntax: 'https://crystal-lang.org/reference/syntax_and_semantics/',
      errors: 'https://crystal-lang.org/reference/syntax_and_semantics/exception_handling.html',
      api: 'https://crystal-lang.org/api/'
    }
  }.freeze

  def self.enhance_error(error_message, language, error_type = nil)
    new.enhance_error(error_message, language, error_type)
  end

  def enhance_error(error_message, language, error_type = nil)
    enhanced = {
      original: error_message,
      message: error_message,
      line_number: nil,
      column: nil,
      suggestions: [],
      documentation_links: [],
      error_type: error_type
    }

    # Extract line number and column from error message
    line_info = extract_line_info(error_message, language)
    enhanced[:line_number] = line_info[:line]
    enhanced[:column] = line_info[:column]
    
    # Generate suggestions based on error message
    enhanced[:suggestions] = generate_suggestions(error_message, language, line_info)
    
    # Add documentation links
    enhanced[:documentation_links] = get_documentation_links(language, error_message, error_type)
    
    # Enhance the message with line number if found
    if enhanced[:line_number]
      enhanced[:message] = format_error_message(error_message, enhanced[:line_number], enhanced[:column])
    end

    enhanced
  end

  def enhance_errors(errors, language)
    errors.map { |error| enhance_error(error, language) }
  end

  private

  def extract_line_info(error_message, language)
    line = nil
    column = nil

    # Common patterns for line numbers in error messages
    patterns = [
      /line\s+(\d+)/i,
      /:(\d+):/,
      /\((\d+),\s*(\d+)\)/,  # (line, column)
      /line\s+(\d+),\s*column\s+(\d+)/i,
      /at\s+line\s+(\d+)/i,
      /:\d+:(\d+):/,  # file:line:column
      /\((\d+)\)/,  # (line)
    ]

    patterns.each do |pattern|
      match = error_message.match(pattern)
      if match
        line = match[1].to_i if match[1]
        column = match[2].to_i if match[2]
        break if line
      end
    end

    # Language-specific patterns
    case language.to_s.downcase
    when 'go'
      # gofmt errors: /path/to/file.go:23:11: expected ';', found 'if'
      match = error_message.match(/:(\d+):(\d+):/)
      if match
        line = match[1].to_i
        column = match[2].to_i
      end
    when 'python'
      # Python errors: File "file.py", line 23, in <module>
      match = error_message.match(/line\s+(\d+)/i)
      line = match[1].to_i if match
      
      # SyntaxError: invalid syntax (<unknown>, line 23)
      match = error_message.match(/line\s+(\d+)\)/)
      line = match[1].to_i if match && !line
    when 'swift'
      # Swift errors: error: file.swift:23:11: error message
      match = error_message.match(/:(\d+):(\d+):/)
      if match
        line = match[1].to_i
        column = match[2].to_i
      end
    when 'crystal'
      # Crystal errors: Error in file.cr:23:11: error message
      match = error_message.match(/:(\d+):(\d+):/)
      if match
        line = match[1].to_i
        column = match[2].to_i
      end
    end

    { line: line, column: column }
  end

  def generate_suggestions(error_message, language, line_info)
    suggestions = []
    error_lower = error_message.downcase

    # Common syntax errors
    if error_lower.include?("expected ';'") || error_lower.include?("missing semicolon")
      suggestions << "Add a semicolon (;) at the end of the statement"
      suggestions << "Check if you're missing a closing brace or parenthesis"
    end

    if error_lower.include?("unexpected") || error_lower.include?("unexpected token")
      suggestions << "Check for missing or extra brackets, braces, or parentheses"
      suggestions << "Verify that all strings are properly closed with quotes"
    end

    if error_lower.include?("undefined") || error_lower.include?("not defined")
      suggestions << "Check if the variable or function name is spelled correctly"
      suggestions << "Ensure the variable is declared before it's used"
      suggestions << "Verify that required imports are included"
    end

    if error_lower.include?("cannot use") || error_lower.include?("type mismatch")
      suggestions << "Check that variable types match the expected type"
      suggestions << "Consider adding explicit type conversions if needed"
    end

    if error_lower.include?("syntax error") || error_lower.include?("invalid syntax")
      suggestions << "Review the syntax around line #{line_info[:line]}" if line_info[:line]
      suggestions << "Check for missing colons, commas, or other punctuation"
      suggestions << "Verify that indentation is correct"
    end

    # Language-specific suggestions
    case language.to_s.downcase
    when 'go'
      if error_lower.include?("expected ';'")
        suggestions << "Go requires semicolons at the end of statements (though they're often implicit)"
        suggestions << "Check if you're missing a closing brace '}'"
      end
      if error_lower.include?("undefined")
        suggestions << "In Go, variables must be declared with 'var' or ':=' before use"
        suggestions << "Check if you need to import a package"
      end
      if error_lower.include?("cannot use")
        suggestions << "Go is statically typed - ensure types match exactly"
        suggestions << "Use type assertions or conversions if needed: Type(value)"
      end

    when 'python'
      if error_lower.include?("indentation")
        suggestions << "Python uses indentation to define code blocks - ensure consistent spacing"
        suggestions << "Use 4 spaces per indentation level (recommended)"
      end
      if error_lower.include?("nameerror") || error_lower.include?("not defined")
        suggestions << "Python variables don't need declaration, but must be assigned before use"
        suggestions << "Check for typos in variable or function names"
      end
      if error_lower.include?("syntaxerror")
        suggestions << "Check for missing colons (:) after if/for/def statements"
        suggestions << "Verify all parentheses, brackets, and braces are properly closed"
      end

    when 'swift'
      if error_lower.include?("expected")
        suggestions << "Swift requires explicit type annotations in some contexts"
        suggestions << "Check for missing colons in type annotations"
      end
      if error_lower.include?("cannot convert")
        suggestions << "Swift is type-safe - ensure types match or use explicit conversions"
        suggestions << "Consider using 'as?' or 'as!' for type casting"
      end
      if error_lower.include?("value of optional")
        suggestions << "Swift optionals must be unwrapped before use"
        suggestions << "Use 'if let' or 'guard let' to safely unwrap optionals"
      end

    when 'crystal'
      if error_lower.include?("undefined")
        suggestions << "Crystal requires explicit type annotations in some cases"
        suggestions << "Check if you need to require a library or module"
      end
      if error_lower.include?("type mismatch")
        suggestions << "Crystal is statically typed - ensure types are compatible"
        suggestions << "Use type conversions if needed: value.to_s, value.to_i, etc."
      end
    end

    suggestions.uniq
  end

  def get_documentation_links(language, error_message, error_type)
    links = []
    lang = language.to_s.downcase
    doc_links = DOCUMENTATION_LINKS[lang] || {}

    # Always include base documentation
    links << { title: "#{lang.capitalize} Documentation", url: doc_links[:base] } if doc_links[:base]
    links << { title: "#{lang.capitalize} Syntax Reference", url: doc_links[:syntax] } if doc_links[:syntax]

    # Add specific documentation based on error type
    error_lower = error_message.downcase
    if error_lower.include?("error") || error_lower.include?("exception")
      links << { title: "Error Handling Guide", url: doc_links[:errors] } if doc_links[:errors]
    end

    # Language-specific links
    case lang
    when 'go'
      if error_lower.include?("package") || error_lower.include?("import")
        links << { title: "Go Packages", url: doc_links[:packages] } if doc_links[:packages]
      end
    when 'python'
      if error_lower.include?("syntax") || error_lower.include?("indentation")
        links << { title: "PEP 8 Style Guide", url: doc_links[:pep8] } if doc_links[:pep8]
      end
    when 'swift'
      links << { title: "Swift API Reference", url: doc_links[:api] } if doc_links[:api]
    when 'crystal'
      links << { title: "Crystal API Reference", url: doc_links[:api] } if doc_links[:api]
    end

    links.uniq
  end

  def format_error_message(original_message, line_number, column = nil)
    # Don't duplicate line number if it's already prominently in the message
    # But we'll still extract and show it separately in the UI
    # Just clean up the message to remove file paths
    cleaned_message = original_message
    
    # Remove temp file paths for cleaner display
    cleaned_message = cleaned_message.gsub(/\/var\/folders\/[^\s]+/, '')
    cleaned_message = cleaned_message.gsub(/\/tmp\/[^\s]+/, '')
    cleaned_message = cleaned_message.gsub(/[A-Z]:\\[^\s]+/, '') # Windows paths
    cleaned_message = cleaned_message.strip
    
    # Remove redundant "Syntax error:" prefix if line info is already there
    cleaned_message = cleaned_message.gsub(/^Syntax error:\s*/, '') if cleaned_message.match(/:\d+:\d+:/)
    
    cleaned_message
  end
end
