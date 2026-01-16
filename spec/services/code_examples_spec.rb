require 'rails_helper'

RSpec.describe CodeExamples, type: :service do
  describe '.list_for_display' do
    it 'returns an array of examples' do
      examples = CodeExamples.list_for_display
      
      expect(examples).to be_an(Array)
      expect(examples).not_to be_empty
    end

    it 'each example has required keys' do
      examples = CodeExamples.list_for_display
      
      examples.each do |example|
        expect(example).to have_key(:name)
        expect(example).to have_key(:description)
        expect(example).to have_key(:code)
        expect(example[:name]).to be_present
        expect(example[:description]).to be_present
        expect(example[:code]).to be_present
      end
    end
  end

  describe '.get' do
    it 'returns example by key' do
      example = CodeExamples.get(:loops)
      
      expect(example).to be_a(Hash)
      expect(example[:name]).to eq("Loops")
      expect(example[:code]).to be_present
    end

    it 'returns nil for invalid key' do
      example = CodeExamples.get(:nonexistent)
      
      expect(example).to be_nil
    end

    it 'has examples for common patterns' do
      expected_keys = [:loops, :conditionals, :functions, :classes, :arrays, :hashes]
      
      expected_keys.each do |key|
        example = CodeExamples.get(key)
        expect(example).not_to be_nil, "Missing example for: #{key}"
        expect(example[:code]).to be_present
      end
    end
  end

  describe 'example code validity' do
    it 'contains valid Ruby code' do
      examples = CodeExamples.list_for_display
      
      examples.each do |example|
        expect {
          require 'parser/current'
          buffer = Parser::Source::Buffer.new('(string)')
          buffer.source = example[:code]
          parser = Parser::CurrentRuby.new
          parser.parse(buffer)
        }.not_to raise_error, "Example #{example[:name]} has invalid Ruby syntax"
      end
    end

    it 'does not contain interpolation errors' do
      examples = CodeExamples.list_for_display
      
      examples.each do |example|
        # Code should not have unescaped interpolations that would cause errors
        # when loaded as a class constant
        expect(example[:code]).not_to match(/#\{[^}]+\}/), 
          "Example #{example[:name]} has interpolation issues"
      end
    end
  end
end
