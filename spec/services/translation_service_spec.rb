require 'rails_helper'

RSpec.describe TranslationService, type: :service do
  describe '#translate' do
    let(:service) { TranslationService.new }
    let(:simple_ruby_code) { 'puts "hello"' }

    it 'translates Ruby to Go' do
      result = service.translate(simple_ruby_code, 'go', validate: false)
      
      expect(result[:code]).to be_present
      expect(result[:valid]).to be true
      expect(result[:code]).to include('fmt.Println')
      expect(result[:code]).to include('package main')
    end

    it 'translates Ruby to Python' do
      result = service.translate(simple_ruby_code, 'python', validate: false)
      
      expect(result[:code]).to be_present
      expect(result[:valid]).to be true
      expect(result[:code]).to include('print')
    end

    it 'translates Ruby to Swift' do
      result = service.translate(simple_ruby_code, 'swift', validate: false)
      
      expect(result[:code]).to be_present
      expect(result[:valid]).to be true
      expect(result[:code]).to include('print')
    end

    it 'translates Ruby to Crystal' do
      result = service.translate(simple_ruby_code, 'crystal', validate: false)
      
      expect(result[:code]).to be_present
      expect(result[:valid]).to be true
      expect(result[:code]).to include('puts')
    end

    it 'raises error for unsupported language' do
      expect {
        service.translate(simple_ruby_code, 'javascript', validate: false)
      }.to raise_error(RuntimeError, /Unsupported target language/)
    end

    it 'handles invalid Ruby syntax' do
      invalid_code = 'puts "unclosed string'
      
      expect {
        service.translate(invalid_code, 'go', validate: false)
      }.to raise_error(RuntimeError, /syntax error/i)
    end

    it 'returns validation results when validate is true' do
      result = service.translate(simple_ruby_code, 'go', validate: true)
      
      expect(result).to have_key(:valid)
      expect(result).to have_key(:errors)
      expect(result).to have_key(:warnings)
      expect(result).to have_key(:enhanced_errors)
    end

    it 'skips validation when validate is false' do
      result = service.translate(simple_ruby_code, 'go', validate: false)
      
      expect(result[:valid]).to be true
      expect(result[:errors]).to eq([])
      expect(result[:warnings]).to eq([])
    end

    context 'with class methods' do
      it 'translates via ruby_to_go' do
        result = TranslationService.ruby_to_go(simple_ruby_code)
        expect(result[:code]).to be_present
      end

      it 'translates via ruby_to_python' do
        result = TranslationService.ruby_to_python(simple_ruby_code)
        expect(result[:code]).to be_present
      end

      it 'translates via ruby_to_swift' do
        result = TranslationService.ruby_to_swift(simple_ruby_code)
        expect(result[:code]).to be_present
      end

      it 'translates via ruby_to_crystal' do
        result = TranslationService.ruby_to_crystal(simple_ruby_code)
        expect(result[:code]).to be_present
      end
    end

    it 'handles complex Ruby code' do
      complex_code = <<~RUBY
        def greet(person_name)
          puts "Hello, " + person_name + "!"
        end
        
        greet("World")
      RUBY
      
      result = service.translate(complex_code, 'go', validate: false)
      
      expect(result[:code]).to be_present
      expect(result[:code]).to include('func')
    end

    it 'normalizes language aliases' do
      go_result1 = service.translate(simple_ruby_code, 'go', validate: false)
      go_result2 = service.translate(simple_ruby_code, 'golang', validate: false)
      
      expect(go_result1[:code]).to eq(go_result2[:code])
    end
  end
end
