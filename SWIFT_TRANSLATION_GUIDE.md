# Ruby to Swift Translation Guide

This document explains how Ruby code is translated to Swift, with Swift-specific syntax and idioms.

## Translation Strategy

### 1. AST Parsing
- Uses the same `parser` gem to convert Ruby source code into an Abstract Syntax Tree (AST)
- Traverses the AST node by node
- Maps each Ruby construct to its Swift equivalent

### 2. Common Mappings

#### Methods → Functions
```ruby
# Ruby
def add(a, b)
  a + b
end
```
```swift
// Swift
func add(a: Any, b: Any) -> Any {
    return a + b
}
```

#### Variables
- Ruby snake_case → Swift camelCase
- Ruby instance variables (@var) → Swift properties
- Ruby local variables → Swift variables

#### Conditionals
```ruby
# Ruby
if x > 0
  puts "positive"
else
  puts "negative"
end
```
```swift
// Swift
if x > 0 {
    print("positive")
} else {
    print("negative")
}
```

#### Loops
```ruby
# Ruby
while x < 10
  x += 1
end
```
```swift
// Swift
while x < 10 {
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
```swift
// Swift
for i in 0..<5 {
    print(i)
}
```

```ruby
# Ruby
[1, 2, 3].each do |x|
  puts x
end
```
```swift
// Swift
for x in [1, 2, 3] {
    print(x)
}
```

#### Arrays
```ruby
# Ruby
arr = [1, 2, 3]
```
```swift
// Swift
var arr = [1, 2, 3]
```

#### Hashes → Dictionaries
```ruby
# Ruby
hash = {a: 1, b: 2}
```
```swift
// Swift
var hash = ["a": 1, "b": 2]
```

#### Classes
```ruby
# Ruby
class Person
  def initialize(name)
    @name = name
  end
end
```
```swift
// Swift
class Person {
    var name: String
    
    init(name: String) {
        self.name = name
    }
}
```

## Method Translations

### Array Methods

| Ruby | Swift | Notes |
|------|-------|-------|
| `array.length` | `array.count` | Count property |
| `array.reverse` | `array.reversed()` | Returns reversed array |
| `array.first` | `array.first` | Optional first element |
| `array.last` | `array.last` | Optional last element |
| `array.join` | `array.joined()` | Join array of strings |
| `array.join(sep)` | `array.joined(separator: sep)` | Join with separator |
| `array.include?(item)` | `array.contains(item)` | Membership check |
| `array.push(item)` | `array.append(item)` | Add to end |
| `array.pop` | `array.removeLast()` | Remove last |
| `array.shift` | `array.removeFirst()` | Remove first |
| `array.sort` | `array.sorted()` | Sort (returns new array) |
| `array.uniq` | `Array(Set(array))` | Remove duplicates |

### String Methods

| Ruby | Swift | Notes |
|------|-------|-------|
| `string.upcase` | `string.uppercased()` | Uppercase |
| `string.downcase` | `string.lowercased()` | Lowercase |
| `string.capitalize` | `string.capitalized` | Capitalize first letter |
| `string.split` | `string.components(separatedBy: .whitespaces)` | Split on whitespace |
| `string.split(sep)` | `string.components(separatedBy: sep)` | Split on separator |
| `string.strip` | `string.trimmingCharacters(in: .whitespaces)` | Remove whitespace |
| `string.gsub(pattern, repl)` | `string.replacingOccurrences(of: pattern, with: repl)` | Global substitution |

### Type Conversions

| Ruby | Swift | Notes |
|------|-------|-------|
| `value.to_i` | `Int(value) ?? 0` | Convert to integer with nil coalescing |
| `value.to_s` | `String(describing: value)` | Convert to string |
| `value.to_f` | `Double(value) ?? 0.0` | Convert to double |

### Dictionary Methods

| Ruby | Swift | Notes |
|------|-------|-------|
| `hash.keys` | `Array(hash.keys)` | Get all keys as array |
| `hash.values` | `Array(hash.values)` | Get all values as array |
| `hash.has_key?(key)` | `hash[key] != nil` | Check if key exists |
| `hash.merge(other)` | `hash.merging(other) { (_, new) in new }` | Merge dictionaries |

## String Interpolation

Ruby uses `#{}` syntax, Swift uses `\(expression)`:

**Ruby:**
```ruby
name = "Alice"
greeting = "Hello, #{name}!"
```

**Swift:**
```swift
let name = "Alice"
let greeting = "Hello, \(name)!"
```

## API/HTTP Calls

Ruby HTTP libraries are translated to Swift's URLSession:

**Ruby:**
```ruby
require 'rest-client'

response = RestClient.get('https://api.example.com/users')
puts response.body
```

**Swift:**
```swift
import Foundation

let url = URL(string: "https://api.example.com/users")!
var request = URLRequest(url: url)
request.httpMethod = "GET"

let task = URLSession.shared.dataTask(with: request) { data, response, error in
    if let error = error {
        print("Error: \(error)")
    } else if let data = data {
        let result = try? JSONSerialization.jsonObject(with: data)
    }
}
task.resume()
```

## Closures

Ruby blocks are translated to Swift closures:

**Ruby:**
```ruby
doubled = [1, 2, 3].map { |x| x * 2 }
evens = [1, 2, 3, 4].select { |x| x.even? }
```

**Swift:**
```swift
let doubled = [1, 2, 3].map { x in x * 2 }
let evens = [1, 2, 3, 4].filter { x in x % 2 == 0 }
```

## Special Values

| Ruby | Swift |
|------|-------|
| `true` | `true` |
| `false` | `false` |
| `nil` | `nil` |

## Type System

Swift is statically typed, so the translator:
- Uses `Any` for unknown types
- Attempts to infer types when possible (Int, Double, String, Bool)
- Uses optionals and nil coalescing where appropriate

## Imports

The translator automatically adds required imports:

- `Foundation` - For basic functionality, URLSession, etc.

## Differences from Ruby

1. **Type Safety**: Swift is statically typed, so type annotations are needed
2. **Optionals**: Swift uses optionals (`Int?`) for values that might be nil
3. **Naming**: Swift uses camelCase instead of snake_case
4. **Closures**: Swift closures use `{ }` syntax with `in` keyword
5. **String Interpolation**: Swift uses `\(expression)` instead of `#{expression}`
6. **Method Calls**: Swift uses named parameters: `method(param: value)`

## Limitations

1. **Metaprogramming**: Ruby's metaprogramming features don't translate directly
2. **Blocks**: Some complex Ruby block patterns may need manual adjustment
3. **Modules**: Ruby modules don't have direct Swift equivalents
4. **Method Missing**: Ruby's `method_missing` doesn't exist in Swift
5. **Duck Typing**: Swift's type system is stricter than Ruby's

## Best Practices

1. **Type Annotations**: Add explicit type annotations for better code quality
2. **Optionals**: Handle optionals properly with `if let` or `guard let`
3. **Error Handling**: Use Swift's `do-catch` for error handling
4. **Structs vs Classes**: Consider using structs for value types
5. **Protocols**: Use protocols for Ruby-like duck typing behavior
6. **Generics**: Use generics for type-safe collections

## Example Translations

### Simple Function
```ruby
def greet(name)
  "Hello, #{name}!"
end
```
```swift
func greet(name: Any) -> String {
    return "Hello, \(name)!"
}
```

### Array Operations
```ruby
arr = [1, 2, 3]
doubled = arr.map { |x| x * 2 }
```
```swift
var arr = [1, 2, 3]
let doubled = arr.map { x in x * 2 }
```

### Dictionary Operations
```ruby
person = {name: "Alice", age: 30}
puts person[:name]
```
```swift
var person = ["name": "Alice", "age": 30]
print(person["name"] ?? "")
```
