class TranslationService
  # Main service class for translating Ruby code to Go, Python, Swift, or Crystal
  
  TRANSLATOR_MAP = {
    'go' => RubyToGoTranslator,
    'golang' => RubyToGoTranslator,
    'python' => RubyToPythonTranslator,
    'py' => RubyToPythonTranslator,
    'swift' => RubyToSwiftTranslator,
    'crystal' => RubyToCrystalTranslator
  }.freeze

  def self.ruby_to_go(ruby_code)
    new.translate(ruby_code, 'go')
  end

  def self.ruby_to_python(ruby_code)
    new.translate(ruby_code, 'python')
  end

  def self.ruby_to_swift(ruby_code)
    new.translate(ruby_code, 'swift')
  end

  def self.ruby_to_crystal(ruby_code)
    new.translate(ruby_code, 'crystal')
  end

  def translate(ruby_code, target_language, validate: true)
    translator_class = TRANSLATOR_MAP[target_language.to_s.downcase]

    unless translator_class
      raise ArgumentError, "Unsupported target language: #{target_language}"
    end

    # Parse Ruby code into AST
    ast = parse_ruby_ast(ruby_code)

    # Convert AST to target language using the translator
    translator = translator_class.new(ruby_code)
    translated_code = translator.translate(ast)
    
    # Log unhandled nodes if any
    unhandled_nodes = translator.get_unhandled_nodes
    if unhandled_nodes.any?
      TranslationLogger.log_untranslatable(
        ruby_code,
        target_language,
        unhandled_nodes
      )
    end

    # Validate and lint the translated code if requested
    if validate
      validation_result = CodeValidator.validate(translated_code, target_language)
      warnings = CodeValidator.generate_warnings(translated_code, target_language)
      
      # Merge validation warnings with generated warnings
      all_warnings = (validation_result.warnings + warnings).uniq
      
      return {
        code: validation_result.formatted_code || translated_code,
        original_code: translated_code,
        valid: validation_result.valid,
        errors: validation_result.errors,
        enhanced_errors: validation_result.enhanced_errors,
        warnings: all_warnings,
        lint_output: validation_result.lint_output
      }
    else
      return {
        code: translated_code,
        original_code: translated_code,
        valid: true,
        errors: [],
        warnings: [],
        lint_output: nil
      }
    end
  rescue Parser::SyntaxError => e
    TranslationLogger.log_error(ruby_code, target_language, e.message, e.class.name)
    enhanced_error = ErrorEnhancer.enhance_error(e.message, 'ruby', 'syntax_error')
    raise "Ruby syntax error: #{enhanced_error[:message]}"
  rescue => e
    TranslationLogger.log_error(ruby_code, target_language, e.message, e.class.name)
    enhanced_error = ErrorEnhancer.enhance_error(e.message, target_language, 'translation_error')
    raise "Translation error: #{enhanced_error[:message]}"
  end

  private

  def parse_ruby_ast(ruby_code)
    require 'parser/current'
    buffer = Parser::Source::Buffer.new('(string)')
    buffer.source = ruby_code
    parser = Parser::CurrentRuby.new
    parser.parse(buffer)
  end
end
