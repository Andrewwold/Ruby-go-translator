# String Interpolation Translation Guide

This document explains how Ruby string interpolation (`#{}`) is translated to Go's `fmt.Sprintf`.

## Basic Interpolation

### Simple Variable Interpolation

**Ruby:**
```ruby
name = "Alice"
greeting = "Hello, #{name}!"
puts greeting
```

**Go Output:**
```go
name := "Alice"
greeting := fmt.Sprintf("Hello, %s!", name)
fmt.Println(greeting)
```

### Multiple Variables

**Ruby:**
```ruby
first = "John"
last = "Doe"
full = "#{first} #{last}"
```

**Go Output:**
```go
first := "John"
last := "Doe"
full := fmt.Sprintf("%s %s", first, last)
```

### Expression Interpolation

**Ruby:**
```ruby
x = 10
y = 20
result = "Sum: #{x + y}"
```

**Go Output:**
```go
x := 10
y := 20
result := fmt.Sprintf("Sum: %v", x + y)
```

## Type-Specific Format Verbs

The translator automatically infers the appropriate format verb based on the interpolated expression:

### Integers

**Ruby:**
```ruby
count = 42
message = "Count: #{count}"
```

**Go Output:**
```go
count := 42
message := fmt.Sprintf("Count: %d", count)
```

### Floats

**Ruby:**
```ruby
price = 19.99
display = "Price: $#{price}"
```

**Go Output:**
```go
price := 19.99
display := fmt.Sprintf("Price: $%f", price)
```

### Booleans

**Ruby:**
```ruby
active = true
status = "Active: #{active}"
```

**Go Output:**
```go
active := true
status := fmt.Sprintf("Active: %t", active)
```

### Method Calls

**Ruby:**
```ruby
num = 42
str = "Number: #{num.to_s}"
```

**Go Output:**
```go
num := 42
str := fmt.Sprintf("Number: %s", num.to_s())
```

## Complex Interpolation

### Nested Expressions

**Ruby:**
```ruby
items = [1, 2, 3]
message = "Items: #{items.length}"
```

**Go Output:**
```go
items := []interface{}{1, 2, 3}
message := fmt.Sprintf("Items: %v", len(items))
```

### String Concatenation in Interpolation

**Ruby:**
```ruby
first = "John"
last = "Doe"
full = "#{first} #{last}"
```

**Go Output:**
```go
first := "John"
last := "Doe"
full := fmt.Sprintf("%s %s", first, last)
```

### Multiple Interpolations

**Ruby:**
```ruby
name = "Alice"
age = 30
city = "New York"
info = "#{name} is #{age} years old and lives in #{city}"
```

**Go Output:**
```go
name := "Alice"
age := 30
city := "New York"
info := fmt.Sprintf("%s is %d years old and lives in %s", name, age, city)
```

## Format Verb Inference

The translator uses the following rules to determine format verbs:

| Ruby Expression Type | Go Format Verb | Example |
|---------------------|---------------|---------|
| Integer literal | `%d` | `"Count: #{42}"` → `fmt.Sprintf("Count: %d", 42)` |
| Float literal | `%f` | `"Price: #{19.99}"` → `fmt.Sprintf("Price: %f", 19.99)` |
| String literal | `%s` | `"Name: #{"John"}"` → `fmt.Sprintf("Name: %s", "John")` |
| Boolean | `%t` | `"Active: #{true}"` → `fmt.Sprintf("Active: %t", true)` |
| Variable (unknown type) | `%v` | `"Value: #{x}"` → `fmt.Sprintf("Value: %v", x)` |
| Method call returning int | `%d` | `"#{num.to_i}"` → `fmt.Sprintf("%d", num.to_i())` |
| Method call returning float | `%f` | `"#{num.to_f}"` → `fmt.Sprintf("%f", num.to_f())` |
| Method call returning string | `%s` | `"#{num.to_s}"` → `fmt.Sprintf("%s", num.to_s())` |

## Special Characters

The translator automatically escapes special characters in string literals:

- `\` → `\\`
- `"` → `\"`
- `\n` → `\\n` (newline)
- `\t` → `\\t` (tab)
- `\r` → `\\r` (carriage return)

**Ruby:**
```ruby
message = "Hello\nWorld"
```

**Go Output:**
```go
message := "Hello\nWorld"
```

## Real-World Examples

### User Greeting

**Ruby:**
```ruby
def greet_user(name, age)
  "Hello, #{name}! You are #{age} years old."
end
```

**Go Output:**
```go
func greetUser(name interface{}, age interface{}) string {
    return fmt.Sprintf("Hello, %v! You are %v years old.", name, age)
}
```

### API Response Message

**Ruby:**
```ruby
status_code = 200
message = "Request completed with status #{status_code}"
puts message
```

**Go Output:**
```go
statusCode := 200
message := fmt.Sprintf("Request completed with status %d", statusCode)
fmt.Println(message)
```

### Formatted Output

**Ruby:**
```ruby
product = "Widget"
price = 29.99
quantity = 3
total = price * quantity
receipt = "Item: #{product}, Price: $#{price}, Qty: #{quantity}, Total: $#{total}"
```

**Go Output:**
```go
product := "Widget"
price := 29.99
quantity := 3
total := price * quantity
receipt := fmt.Sprintf("Item: %s, Price: $%f, Qty: %v, Total: $%v", product, price, quantity, total)
```

## Limitations

1. **Type Inference**: The translator uses `%v` (generic) for variables when the type cannot be determined. You may need to manually specify types for better Go code.

2. **Complex Expressions**: Very complex expressions inside `#{}` may not translate perfectly and might need manual adjustment.

3. **String Methods**: Some Ruby string methods used in interpolation (like `capitalize`, `upcase`) are translated but may need type assertions in Go.

4. **Nested Interpolation**: Deeply nested interpolations might need manual review.

## Best Practices

1. **Type Safety**: Consider adding type assertions in Go for better type safety:
   ```go
   name := "Alice"
   age := 30
   // Instead of %v, use specific types when known
   message := fmt.Sprintf("%s is %d years old", name, age)
   ```

2. **Format Precision**: For floats, you might want to specify precision:
   ```go
   price := 19.99
   // Use %.2f for 2 decimal places
   display := fmt.Sprintf("Price: $%.2f", price)
   ```

3. **Error Handling**: When using `fmt.Sprintf`, remember that it doesn't return errors, but the expressions inside might need error handling.
