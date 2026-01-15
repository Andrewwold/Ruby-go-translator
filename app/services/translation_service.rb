class TranslationService
  # Main service class for translating Ruby code to Go
  
  def self.ruby_to_go(ruby_code)
    new.translate(ruby_code)
  end

  def translate(ruby_code)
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

  private

  def parse_ruby_ast(ruby_code)
    require 'parser/current'
    buffer = Parser::Source::Buffer.new('(string)')
    buffer.source = ruby_code
    parser = Parser::CurrentRuby.new
    parser.parse(buffer)
  end
end
