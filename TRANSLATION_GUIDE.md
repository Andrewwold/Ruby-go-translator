# Ruby to Go Translation Guide

This document explains the translation strategy and mappings used to convert Ruby code to Go.

## Translation Strategy

### 1. AST Parsing
- Use the `parser` gem to convert Ruby source code into an Abstract Syntax Tree (AST)
- Traverse the AST node by node
- Map each Ruby construct to its Go equivalent

### 2. Common Mappings

#### Methods → Functions
```ruby
# Ruby
def add(a, b)
  a + b
end
```
```go
// Go
func add(a, b interface{}) interface{} {
    return a + b
}
```

#### Variables
- Ruby snake_case → Go camelCase
- Ruby instance variables (@var) → Go struct fields
- Ruby local variables → Go local variables

#### Conditionals
```ruby
# Ruby
if x > 0
  puts "positive"
else
  puts "negative"
end
```
```go
// Go
if x > 0 {
    fmt.Println("positive")
} else {
    fmt.Println("negative")
}
```

#### Loops
```ruby
# Ruby
while x < 10
  x += 1
end
```
```go
// Go
for x < 10 {
    x += 1
}
```

#### Blocks
```ruby
# Ruby
5.times do |i|
  puts i
end
```
```go
// Go
for i := 0; i < 5; i++ {
    fmt.Println(i)
}
```

```ruby
# Ruby
[1, 2, 3].each do |x|
  puts x
end
```
```go
// Go
for _, x := range []interface{}{1, 2, 3} {
    fmt.Println(x)
}
```

#### Arrays
```ruby
# Ruby
arr = [1, 2, 3]
```
```go
// Go
arr := []interface{}{1, 2, 3}
```

#### Hashes → Maps
```ruby
# Ruby
hash = {a: 1, b: 2}
```
```go
// Go
hash := map[interface{}]interface{}{"a": 1, "b": 2}
```

#### Classes → Structs
```ruby
# Ruby
class Person
  def initialize(name)
    @name = name
  end
end
```
```go
// Go
type Person struct {
    name string
}

func NewPerson(name string) *Person {
    return &Person{name: name}
}
```

## Implementation Details

### Node Type Handling

The `RubyToGoTranslator` class handles these AST node types:

- `:begin` - Block of statements
- `:def` - Method definitions
- `:send` - Method calls
- `:if` - Conditional statements
- `:while`, `:until` - Loops
- `:return` - Return statements
- `:lvar`, `:ivar`, `:cvar`, `:gvar` - Variables
- `:int`, `:float` - Numbers
- `:str`, `:dstr` - Strings
- `:true`, `:false` - Booleans
- `:nil` - Nil values
- `:block` - Blocks/closures
- `:class` - Class definitions
- `:module` - Module definitions
- `:array` - Arrays
- `:hash` - Hashes
- `:casgn`, `:lvasgn`, `:ivasgn` - Assignments

### Type Inference

The translator attempts to infer Go types from Ruby code:
- Integer operations → `int`
- Float operations → `float64`
- String operations → `string`
- Boolean operations → `bool`
- Unknown types → `interface{}`

### Limitations

Current implementation has limitations:

1. **Type System**: Ruby is dynamically typed, Go is statically typed
   - Solution: Use `interface{}` for unknown types, or implement type inference

2. **Metaprogramming**: Ruby's metaprogramming features don't translate directly
   - Solution: Generate equivalent Go code patterns where possible

3. **Blocks/Closures**: Ruby blocks are more flexible than Go closures
   - Solution: Convert to Go anonymous functions or appropriate loops

4. **Modules/Mixins**: Ruby modules don't have direct Go equivalents
   - Solution: Convert to Go interfaces or composition patterns

5. **Method Missing**: Ruby's `method_missing` doesn't exist in Go
   - Solution: Not translatable, would need manual refactoring

6. **Duck Typing**: Ruby's duck typing vs Go's interfaces
   - Solution: Generate interface definitions where possible

## Extending the Translator

### Adding New Node Types

1. Add a case in `process_node` method
2. Create a `process_<node_type>` method
3. Handle the node's children appropriately
4. Generate equivalent Go code

### Improving Type Inference

1. Track variable types through assignments
2. Analyze method return types
3. Use type hints or annotations
4. Implement a type inference algorithm

### Handling Ruby-Specific Features

For features that don't map directly:
1. Identify the Ruby pattern
2. Find the closest Go equivalent
3. Generate code that achieves the same result
4. Add comments explaining the translation

## Testing Examples

### Simple Function
```ruby
def greet(name)
  "Hello, #{name}!"
end
```

### Conditional Logic
```ruby
def max(a, b)
  if a > b
    a
  else
    b
  end
end
```

### Loops
```ruby
def sum_array(arr)
  total = 0
  arr.each do |x|
    total += x
  end
  total
end
```

### Classes
```ruby
class Calculator
  def add(a, b)
    a + b
  end
end
```

## Future Enhancements

1. **Better Type Inference**: Implement a full type inference system
2. **Error Handling**: Add proper error handling translation
3. **Standard Library Mapping**: Map Ruby stdlib to Go equivalents
4. **Code Formatting**: Use `gofmt` to format generated code
5. **Validation**: Validate generated Go code compiles
6. **Comments**: Preserve Ruby comments in Go code
7. **Multi-file Support**: Handle require/import statements
