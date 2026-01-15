class TranslationService
  # Main service class for translating Ruby code to Go, Python, Swift, or Crystal
  
  def self.ruby_to_go(ruby_code)
    new.translate_to_go(ruby_code)
  end

  def self.ruby_to_python(ruby_code)
    new.translate_to_python(ruby_code)
  end

  def self.ruby_to_swift(ruby_code)
    new.translate_to_swift(ruby_code)
  end

  def self.ruby_to_crystal(ruby_code)
    new.translate_to_crystal(ruby_code)
  end

  def translate_to_go(ruby_code)
    # Parse Ruby code into AST
    ast = parse_ruby_ast(ruby_code)
    
    # Convert AST to Go code using the translator
    translator = RubyToGoTranslator.new
    go_code = translator.translate(ast)
    
    go_code
  rescue Parser::SyntaxError => e
    raise "Ruby syntax error: #{e.message}"
  rescue => e
    raise "Translation error: #{e.message}"
  end

  def translate_to_python(ruby_code)
    # Parse Ruby code into AST
    ast = parse_ruby_ast(ruby_code)
    
    # Convert AST to Python code using the translator
    translator = RubyToPythonTranslator.new
    python_code = translator.translate(ast)
    
    python_code
  rescue Parser::SyntaxError => e
    raise "Ruby syntax error: #{e.message}"
  rescue => e
    raise "Translation error: #{e.message}"
  end

  def translate_to_swift(ruby_code)
    # Parse Ruby code into AST
    ast = parse_ruby_ast(ruby_code)
    
    # Convert AST to Swift code using the translator
    translator = RubyToSwiftTranslator.new
    swift_code = translator.translate(ast)
    
    swift_code
  rescue Parser::SyntaxError => e
    raise "Ruby syntax error: #{e.message}"
  rescue => e
    raise "Translation error: #{e.message}"
  end

  def translate_to_crystal(ruby_code)
    # Parse Ruby code into AST
    ast = parse_ruby_ast(ruby_code)
    
    # Convert AST to Crystal code using the translator
    translator = RubyToCrystalTranslator.new
    crystal_code = translator.translate(ast)
    
    crystal_code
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
