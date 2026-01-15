# Ruby to Crystal Translation Guide

This document explains how Ruby code is translated to Crystal. Since Crystal was designed to have Ruby-like syntax, many translations are very straightforward!

## Translation Strategy

### 1. AST Parsing
- Uses the same `parser` gem to convert Ruby source code into an Abstract Syntax Tree (AST)
- Traverses the AST node by node
- Maps each Ruby construct to its Crystal equivalent (which is often identical!)

### 2. Why Crystal is Easy to Translate

Crystal was specifically designed to have Ruby-like syntax, so:
- **Same syntax for blocks**: `array.each { |x| ... }` works the same
- **Same string interpolation**: `"Hello, #{name}!"` works the same
- **Same method calls**: `array.map`, `array.select`, etc. work the same
- **Same control structures**: `if/else/end`, `while/end`, etc.
- **Same naming**: Both use `snake_case`

The main differences are:
- **Type annotations**: Crystal is statically typed (but has type inference)
- **Compilation**: Crystal compiles to native code
- **Performance**: Much faster than Ruby

## Common Mappings

### Methods → Functions
```ruby
# Ruby
def add(a, b)
  a + b
end
```
```crystal
# Crystal (almost identical!)
def add(a, b)
  a + b
end
```

### Variables
- Ruby snake_case → Crystal snake_case (same!)
- Ruby instance variables (@var) → Crystal instance variables (@var)
- Ruby local variables → Crystal local variables

### Conditionals
```ruby
# Ruby
if x > 0
  puts "positive"
else
  puts "negative"
end
```
```crystal
# Crystal (identical!)
if x > 0
  puts "positive"
else
  puts "negative"
end
```

### Loops
```ruby
# Ruby
while x < 10
  x += 1
end
```
```crystal
# Crystal (identical!)
while x < 10
  x += 1
end
```

### Blocks
```ruby
# Ruby
5.times do |i|
  puts i
end
```
```crystal
# Crystal (identical!)
5.times do |i|
  puts i
end
```

```ruby
# Ruby
[1, 2, 3].each do |x|
  puts x
end
```
```crystal
# Crystal (identical!)
[1, 2, 3].each do |x|
  puts x
end
```

### Arrays
```ruby
# Ruby
arr = [1, 2, 3]
```
```crystal
# Crystal (identical!)
arr = [1, 2, 3]
```

### Hashes
```ruby
# Ruby
hash = {a: 1, b: 2}
```
```crystal
# Crystal (slight difference: => instead of :)
hash = {"a" => 1, "b" => 2}
```

## Method Translations

Most Ruby methods work the same in Crystal! Here are the ones that are identical:

### Array Methods (Same!)

| Ruby | Crystal | Notes |
|------|---------|-------|
| `array.length` | `array.size` | Crystal uses `size` |
| `array.reverse` | `array.reverse` | Same! |
| `array.first` | `array.first` | Same! |
| `array.last` | `array.last` | Same! |
| `array.join` | `array.join` | Same! |
| `array.include?(item)` | `array.includes?(item)` | Crystal uses `includes?` |
| `array.push(item)` | `array << item` | Same! |
| `array.pop` | `array.pop` | Same! |
| `array.shift` | `array.shift` | Same! |
| `array.sort` | `array.sort` | Same! |
| `array.uniq` | `array.uniq` | Same! |

### String Methods (Same!)

| Ruby | Crystal | Notes |
|------|---------|-------|
| `string.upcase` | `string.upcase` | Same! |
| `string.downcase` | `string.downcase` | Same! |
| `string.capitalize` | `string.capitalize` | Same! |
| `string.split` | `string.split` | Same! |
| `string.strip` | `string.strip` | Same! |
| `string.gsub(pattern, repl)` | `string.gsub(pattern, repl)` | Same! |

### Type Conversions (Same!)

| Ruby | Crystal | Notes |
|------|---------|-------|
| `value.to_i` | `value.to_i` | Same! |
| `value.to_s` | `value.to_s` | Same! |
| `value.to_f` | `value.to_f` | Same! |

### Hash Methods (Same!)

| Ruby | Crystal | Notes |
|------|---------|-------|
| `hash.keys` | `hash.keys` | Same! |
| `hash.values` | `hash.values` | Same! |
| `hash.has_key?(key)` | `hash.has_key?(key)` | Same! |
| `hash.merge(other)` | `hash.merge(other)` | Same! |

## String Interpolation

**Ruby:**
```ruby
name = "Alice"
greeting = "Hello, #{name}!"
```

**Crystal:**
```crystal
name = "Alice"
greeting = "Hello, #{name}!"
```

**They're identical!** Crystal uses the exact same string interpolation syntax.

## API/HTTP Calls

Ruby HTTP libraries are translated to Crystal's HTTP::Client:

**Ruby:**
```ruby
require 'rest-client'

response = RestClient.get('https://api.example.com/users')
puts response.body
```

**Crystal:**
```crystal
require "http/client"

client = HTTP::Client.new(URI.parse("https://api.example.com/users"))
response = client.get("https://api.example.com/users")
puts response.body
```

## Blocks and Iterators

Ruby blocks translate directly to Crystal blocks:

**Ruby:**
```ruby
doubled = [1, 2, 3].map { |x| x * 2 }
evens = [1, 2, 3, 4].select { |x| x.even? }
```

**Crystal:**
```crystal
doubled = [1, 2, 3].map { |x| x * 2 }
evens = [1, 2, 3, 4].select { |x| x.even? }
```

**They're identical!**

## Special Values

| Ruby | Crystal |
|------|---------|
| `true` | `true` |
| `false` | `false` |
| `nil` | `nil` |

## Type System

Crystal is statically typed but has type inference:

```ruby
# Ruby (dynamic typing)
def add(a, b)
  a + b
end
```

```crystal
# Crystal (type inference - types are inferred automatically)
def add(a, b)
  a + b
end

# Or with explicit types:
def add(a : Int32, b : Int32) : Int32
  a + b
end
```

## Requires/Imports

Ruby uses `require`, Crystal also uses `require`:

**Ruby:**
```ruby
require 'json'
require 'net/http'
```

**Crystal:**
```crystal
require "json"
require "http/client"
```

## Differences from Ruby

1. **Type System**: Crystal is statically typed (but has inference)
2. **Compilation**: Crystal compiles to native code
3. **Performance**: Much faster execution
4. **Hash Syntax**: Crystal uses `=>` instead of `:` for hash literals
5. **Some Method Names**: Minor differences like `size` vs `length`, `includes?` vs `include?`

## Advantages of Crystal

1. **Performance**: Compiles to native code, much faster than Ruby
2. **Type Safety**: Catches errors at compile time
3. **Familiar Syntax**: If you know Ruby, you know Crystal
4. **Concurrency**: Built-in support for fibers and channels
5. **Memory Safety**: No null pointer exceptions

## Limitations

1. **Metaprogramming**: Some Ruby metaprogramming features are limited
2. **Dynamic Features**: Can't do everything Ruby can do dynamically
3. **Ecosystem**: Smaller library ecosystem than Ruby
4. **Compilation**: Need to compile before running (unlike Ruby's interpreted execution)

## Best Practices

1. **Type Annotations**: Add explicit types for better performance and clarity
2. **Compile-Time Checks**: Use Crystal's type system to catch errors early
3. **Performance**: Take advantage of Crystal's speed for performance-critical code
4. **Concurrency**: Use fibers and channels for concurrent programming
5. **Shards**: Use Crystal's package manager (Shards) for dependencies

## Example Translations

### Simple Function
```ruby
def greet(name)
  "Hello, #{name}!"
end
```
```crystal
def greet(name)
  "Hello, #{name}!"
end
```
**Identical!**

### Array Operations
```ruby
arr = [1, 2, 3]
doubled = arr.map { |x| x * 2 }
```
```crystal
arr = [1, 2, 3]
doubled = arr.map { |x| x * 2 }
```
**Identical!**

### Classes
```ruby
class Person
  def initialize(name)
    @name = name
  end
end
```
```crystal
class Person
  def initialize(name)
    @name = name
  end
end
```
**Identical!**

## Why Translate Ruby to Crystal?

1. **Performance**: Get Ruby-like syntax with C-like performance
2. **Type Safety**: Catch errors at compile time
3. **Easy Migration**: Code looks almost identical
4. **Native Compilation**: Deploy compiled binaries
5. **Concurrency**: Built-in support for concurrent programming

Crystal is essentially "Ruby with types and speed" - making it one of the easiest languages to translate Ruby code to!
