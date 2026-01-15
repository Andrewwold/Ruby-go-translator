# Ruby Gems for Ruby-to-Go Translation

This document outlines the gems added to the project and their purposes for building a Ruby-to-Go translator.

## Core Parsing Gems

### `parser` (~> 3.3)
- **Purpose**: Converts Ruby source code into an Abstract Syntax Tree (AST)
- **Usage**: Parse Ruby code to understand its structure before translation
- **Documentation**: https://github.com/whitequark/parser
- **Example**:
  ```ruby
  require 'parser/current'
  ast = Parser::CurrentRuby.parse("def hello; puts 'world'; end")
  ```

### `syntax_tree` (~> 6.1)
- **Purpose**: Modern Ruby parser with better performance and a cleaner API
- **Usage**: Alternative to `parser` gem, provides a more structured AST representation
- **Documentation**: https://github.com/ruby-syntax-tree/syntax_tree
- **Note**: This is the newer, recommended parser for Ruby code analysis

### `rouge` (~> 4.2)
- **Purpose**: Syntax highlighting library for multiple languages including Ruby and Go
- **Usage**: Display formatted code in the UI with proper syntax highlighting
- **Documentation**: https://github.com/rouge-ruby/rouge
- **Example**:
  ```ruby
  require 'rouge'
  formatter = Rouge::Formatters::HTML.new
  lexer = Rouge::Lexers::Ruby.new
  formatter.format(lexer.lex("def hello; end"))
  ```

## Additional Gems to Consider

### For Advanced AST Manipulation
- **`unparser`**: Can generate Ruby code from AST (useful for testing/validation)
- **`ast`**: Additional AST utilities and visitors

### For Code Analysis
- **`rubocop`**: Already available via `rubocop-rails-omakase`, can be used for code analysis
- **`ruby_parser`**: Alternative parser (older, but still maintained)

### For Go Code Generation
- **`go`**: Ruby wrapper for Go toolchain (if you want to validate generated Go code)
- Note: Go code generation will likely be custom code you write based on the Ruby AST

## Implementation Strategy

1. **Parse Ruby Code**: Use `parser` or `syntax_tree` to convert Ruby code to AST
2. **Traverse AST**: Walk through the AST nodes to understand the code structure
3. **Map to Go Constructs**: Convert Ruby AST nodes to equivalent Go code patterns
4. **Generate Go Code**: Build Go source code string from the mapped constructs
5. **Format & Highlight**: Use `rouge` to highlight the output for display

## Example Translation Flow

```ruby
# 1. Parse Ruby
ruby_code = "def add(a, b); a + b; end"
ast = Parser::CurrentRuby.parse(ruby_code)

# 2. Traverse and map
# (This is where your custom logic goes)

# 3. Generate Go
go_code = <<~GO
  func add(a, b int) int {
      return a + b
  }
GO
```

## Next Steps

1. Implement AST traversal logic in `TranslationService`
2. Create mapping rules for common Ruby patterns to Go equivalents
3. Handle edge cases (blocks, modules, classes, etc.)
4. Add syntax highlighting to the output
5. Consider adding validation for both input (Ruby) and output (Go) code
