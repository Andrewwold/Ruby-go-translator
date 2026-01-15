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

  def translate(ruby_code, target_language)
    translator_class = TRANSLATOR_MAP[target_language.to_s.downcase]
    
    unless translator_class
      raise ArgumentError, "Unsupported target language: #{target_language}"
    end

    # Parse Ruby code into AST
    ast = parse_ruby_ast(ruby_code)
    
    # Convert AST to target language using the translator
    translator = translator_class.new
    translator.translate(ast)
  rescue Parser::SyntaxError => e
    raise "Ruby syntax error: #{e.message}"
  rescue => e
    raise "Translation error: #{e.message}"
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
