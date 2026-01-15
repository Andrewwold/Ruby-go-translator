# Ruby to Python Translation Guide

This document explains how Ruby code is translated to Python, similar to the Go translation but with Python-specific syntax and idioms.

## Translation Strategy

### 1. AST Parsing
- Uses the same `parser` gem to convert Ruby source code into an Abstract Syntax Tree (AST)
- Traverses the AST node by node
- Maps each Ruby construct to its Python equivalent

### 2. Common Mappings

#### Methods → Functions
```ruby
# Ruby
def add(a, b)
  a + b
end
```
```python
# Python
def add(a, b):
    return a + b
```

#### Variables
- Ruby snake_case → Python snake_case (same convention!)
- Ruby instance variables (@var) → Python instance variables (self.var)
- Ruby local variables → Python local variables

#### Conditionals
```ruby
# Ruby
if x > 0
  puts "positive"
else
  puts "negative"
end
```
```python
# Python
if x > 0:
    print("positive")
else:
    print("negative")
```

#### Loops
```ruby
# Ruby
while x < 10
  x += 1
end
```
```python
# Python
while x < 10:
    x += 1
```

#### Blocks
```ruby
# Ruby
5.times do |i|
  puts i
end
```
```python
# Python
for i in range(5):
    print(i)
```

```ruby
# Ruby
[1, 2, 3].each do |x|
  puts x
end
```
```python
# Python
for x in [1, 2, 3]:
    print(x)
```

#### Arrays → Lists
```ruby
# Ruby
arr = [1, 2, 3]
```
```python
# Python
arr = [1, 2, 3]
```

#### Hashes → Dictionaries
```ruby
# Ruby
hash = {a: 1, b: 2}
```
```python
# Python
hash = {"a": 1, "b": 2}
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
```python
# Python
class Person:
    def __init__(self, name):
        self.name = name
```

## Method Translations

### Array Methods

| Ruby | Python | Notes |
|------|--------|-------|
| `array.length` | `len(array)` | Built-in function |
| `array.reverse` | `array[::-1]` | Slice notation |
| `array.first` | `array[0]` | First element |
| `array.last` | `array[-1]` | Last element |
| `array.join` | `''.join(array)` | Join with empty string |
| `array.join(sep)` | `sep.join(array)` | Join with separator |
| `array.include?(item)` | `item in array` | Membership check |
| `array.push(item)` | `array.append(item)` | Add to end |
| `array.pop` | `array.pop()` | Remove last |
| `array.shift` | `array.pop(0)` | Remove first |
| `array.sort` | `sorted(array)` | Sort (returns new list) |
| `array.uniq` | `list(set(array))` | Remove duplicates |

### String Methods

| Ruby | Python | Notes |
|------|--------|-------|
| `string.upcase` | `string.upper()` | Uppercase |
| `string.downcase` | `string.lower()` | Lowercase |
| `string.capitalize` | `string.capitalize()` | Capitalize first letter |
| `string.split` | `string.split()` | Split on whitespace |
| `string.split(sep)` | `string.split(sep)` | Split on separator |
| `string.strip` | `string.strip()` | Remove whitespace |
| `string.gsub(pattern, repl)` | `re.sub(pattern, repl, string)` | Global substitution |
| `string.reverse` | `string[::-1]` | Reverse string |

### Type Conversions

| Ruby | Python | Notes |
|------|--------|-------|
| `value.to_i` | `int(value)` | Convert to integer |
| `value.to_s` | `str(value)` | Convert to string |
| `value.to_f` | `float(value)` | Convert to float |

### Hash/Dictionary Methods

| Ruby | Python | Notes |
|------|--------|-------|
| `hash.keys` | `list(hash.keys())` | Get all keys |
| `hash.values` | `list(hash.values())` | Get all values |
| `hash.has_key?(key)` | `key in hash` | Check if key exists |
| `hash.merge(other)` | `{**hash, **other}` | Merge dictionaries |

## String Interpolation

Ruby uses `#{}` syntax, Python uses f-strings:

**Ruby:**
```ruby
name = "Alice"
greeting = "Hello, #{name}!"
```

**Python:**
```python
name = "Alice"
greeting = f"Hello, {name}!"
```

## API/HTTP Calls

Ruby HTTP libraries are translated to Python's `requests` library:

**Ruby:**
```ruby
require 'rest-client'

response = RestClient.get('https://api.example.com/users')
puts response.body
```

**Python:**
```python
import requests

response = requests.get("https://api.example.com/users")
print(response.text)
```

**Ruby with options:**
```ruby
RestClient.post(
  'https://api.example.com/users',
  { name: 'John' }.to_json,
  { content_type: :json }
)
```

**Python:**
```python
import requests

response = requests.post(
    "https://api.example.com/users",
    json={"name": "John"},
    headers={"Content-Type": "application/json"}
)
```

## List Comprehensions

Ruby blocks are often translated to Python list comprehensions:

**Ruby:**
```ruby
doubled = [1, 2, 3].map { |x| x * 2 }
evens = [1, 2, 3, 4].select { |x| x.even? }
```

**Python:**
```python
doubled = [x * 2 for x in [1, 2, 3]]
evens = [x for x in [1, 2, 3, 4] if x % 2 == 0]
```

## Special Values

| Ruby | Python |
|------|--------|
| `true` | `True` |
| `false` | `False` |
| `nil` | `None` |

## Imports

The translator automatically adds required imports:

- `random` - For random number generation
- `re` - For regular expressions
- `requests` - For HTTP requests

## Differences from Go Translation

1. **Syntax**: Python uses colons and indentation instead of braces
2. **Type System**: Python is dynamically typed like Ruby, so no type annotations needed
3. **Naming**: Both Ruby and Python use snake_case, so variable names stay the same
4. **List Comprehensions**: Python has powerful list comprehensions that map well to Ruby blocks
5. **String Formatting**: Python f-strings are more similar to Ruby interpolation than Go's fmt.Sprintf

## Limitations

1. **Metaprogramming**: Ruby's metaprogramming features don't translate directly
2. **Blocks**: Some complex Ruby block patterns may need manual adjustment
3. **Modules**: Ruby modules don't have direct Python equivalents
4. **Method Missing**: Ruby's `method_missing` doesn't exist in Python
5. **Duck Typing**: Both languages support it, but patterns may differ

## Best Practices

1. **Type Hints**: Consider adding type hints to translated Python code for better IDE support
2. **Error Handling**: Python uses exceptions like Ruby, but patterns may differ
3. **List vs Tuple**: Python has both lists and tuples - choose appropriately
4. **Dictionary vs Object**: Consider using dataclasses or namedtuples for structured data
5. **Testing**: Python's testing frameworks (pytest, unittest) are different from Ruby's
