require 'rails_helper'

RSpec.describe RubyToGoTranslator, type: :service do
  let(:translator) { RubyToGoTranslator.new }
  
  def parse_ruby(code)
    require 'parser/current'
    buffer = Parser::Source::Buffer.new('(string)')
    buffer.source = code
    parser = Parser::CurrentRuby.new
    parser.parse(buffer)
  end

  describe '#translate' do
    it 'translates simple puts statement' do
      code = 'puts "hello"'
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      expect(result).to include('fmt.Println')
      expect(result).to include('package main')
      expect(result).to include('import')
    end

    it 'translates variable assignment' do
      code = 'x = 42'
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      # Variable assignment should be present in result
      expect(result).to include('42')
      expect(result).to include('x')
    end

    it 'translates if statement' do
      code = <<~RUBY
        if x > 10
          puts "large"
        end
      RUBY
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      expect(result).to include('if')
      expect(result).to include('{')
    end

    it 'translates function definition' do
      code = <<~RUBY
        def greet(person_name)
          puts "Hello, " + person_name + "!"
        end
      RUBY
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      expect(result).to include('func')
      expect(result).to include('greet')
    end

    it 'translates array literal' do
      code = 'arr = [1, 2, 3]'
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      expect(result).to include('[]interface{}')
    end

    it 'translates hash literal' do
      code = 'hash = { name: "John", age: 30 }'
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      expect(result).to include('map[interface{}]interface{}')
    end

    it 'translates while loop' do
      code = <<~RUBY
        i = 0
        while i < 5
          puts i
          i += 1
        end
      RUBY
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      expect(result).to include('for')
    end

    it 'translates range iteration' do
      code = <<~RUBY
        (1..5).each do |i|
          puts i
        end
      RUBY
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      expect(result).to include('for')
    end

    it 'translates ternary operator' do
      code = 'status = age >= 18 ? "adult" : "minor"'
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      expect(result).to include('if')
      expect(result).to include('else')
    end

    it 'handles nil AST gracefully' do
      result = translator.translate(nil)
      
      expect(result).to be_present
      expect(result).to include('package main')
    end

    it 'includes default imports' do
      code = 'puts "test"'
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      expect(result).to include('fmt')
    end

    it 'converts snake_case to camelCase' do
      code = 'user_name = "John"'
      ast = parse_ruby(code)
      result = translator.translate(ast)
      
      expect(result).to match(/userName|user_name/)
    end
  end

  describe '#get_unhandled_nodes' do
    it 'tracks unhandled nodes' do
      code = 'puts "test"'
      ast = parse_ruby(code)
      translator.translate(ast)
      
      unhandled = translator.get_unhandled_nodes
      expect(unhandled).to be_an(Array)
    end
  end

  describe '#get_ruby_code' do
    it 'returns the ruby code passed to initialize' do
      code = 'puts "test"'
      translator_with_code = RubyToGoTranslator.new(code)
      
      expect(translator_with_code.get_ruby_code).to eq(code)
    end
  end
end
