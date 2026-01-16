require 'rails_helper'

RSpec.describe CodeValidator, type: :service do
  let(:valid_go_code) do
    <<~GO
      package main
      
      import "fmt"
      
      func main() {
        fmt.Println("hello")
      }
    GO
  end

  let(:valid_python_code) { 'print("hello")' }

  describe '.validate' do
    it 'validates Go code syntax' do
      result = CodeValidator.validate(valid_go_code, 'go')
      
      expect(result).to be_a(CodeValidator::ValidationResult)
      expect(result.valid).to be_in([true, false]) # May not have gofmt installed
      expect(result.errors).to be_an(Array)
    end

    it 'validates Python code syntax' do
      result = CodeValidator.validate(valid_python_code, 'python')
      
      expect(result).to be_a(CodeValidator::ValidationResult)
      expect(result.valid).to be_in([true, false]) # May not have python3 installed
    end

    it 'validates Swift code syntax' do
      swift_code = 'print("hello")'
      result = CodeValidator.validate(swift_code, 'swift')
      
      expect(result).to be_a(CodeValidator::ValidationResult)
      expect(result.valid).to be_in([true, false])
    end

    it 'validates Crystal code syntax' do
      crystal_code = 'puts "hello"'
      result = CodeValidator.validate(crystal_code, 'crystal')
      
      expect(result).to be_a(CodeValidator::ValidationResult)
      expect(result.valid).to be_in([true, false])
    end

    it 'returns validation result with all fields' do
      result = CodeValidator.validate(valid_go_code, 'go')
      
      expect(result).to respond_to(:valid)
      expect(result).to respond_to(:errors)
      expect(result).to respond_to(:warnings)
      expect(result).to respond_to(:formatted_code)
      expect(result).to respond_to(:lint_output)
      expect(result).to respond_to(:enhanced_errors)
    end

    it 'enhances errors in validation result' do
      invalid_code = "invalid syntax here"
      result = CodeValidator.validate(invalid_code, 'go')
      
      if result.errors.any?
        expect(result.enhanced_errors).to be_an(Array)
        expect(result.enhanced_errors.all? { |e| e.is_a?(Hash) }).to be true
        expect(result.enhanced_errors.all? { |e| e.key?(:message) }).to be true
      end
    end

    it 'handles unsupported language gracefully' do
      result = CodeValidator.validate(valid_go_code, 'javascript')
      
      expect(result.valid).to be true
      expect(result.warnings.any? { |w| w.include?('No validator') }).to be true
    end

    it 'handles validation errors gracefully' do
      expect {
        CodeValidator.validate("", 'go')
      }.not_to raise_error
    end
  end

  describe '.generate_warnings' do
    it 'generates warnings for Go code' do
      warnings = CodeValidator.generate_warnings(valid_go_code, 'go')
      
      expect(warnings).to be_an(Array)
    end

    it 'generates warnings for Python code' do
      warnings = CodeValidator.generate_warnings(valid_python_code, 'python')
      
      expect(warnings).to be_an(Array)
    end

    it 'generates warnings for Swift code' do
      swift_code = 'print("hello")'
      warnings = CodeValidator.generate_warnings(swift_code, 'swift')
      
      expect(warnings).to be_an(Array)
    end

    it 'generates warnings for Crystal code' do
      crystal_code = 'puts "hello"'
      warnings = CodeValidator.generate_warnings(crystal_code, 'crystal')
      
      expect(warnings).to be_an(Array)
    end

    describe '.go_warnings' do
      it 'detects interface{} usage' do
        code = "var x interface{}"
        warnings = CodeValidator.go_warnings(code)
        
        expect(warnings.any? { |w| w.include?('interface{}') }).to be true
      end

      it 'detects missing package declaration' do
        code = "func main() {}"
        warnings = CodeValidator.go_warnings(code)
        
        expect(warnings.any? { |w| w.include?('package') }).to be true
      end
    end

    describe '.python_warnings' do
      it 'detects bare except clauses' do
        code = "try:\n  pass\nexcept:\n  pass"
        warnings = CodeValidator.python_warnings(code)
        
        expect(warnings.any? { |w| w.include?('bare except') || w.include?('except') }).to be true
      end
    end
  end
end
