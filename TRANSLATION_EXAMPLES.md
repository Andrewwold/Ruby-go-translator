# Translation Examples

This document shows example Ruby code and their Go translations.

## Basic Examples

### Simple Function
**Ruby:**
```ruby
def add(a, b)
  a + b
end
```

**Go Output:**
```go
func add(a, b interface{}) interface{} {
    return a + b
}
```

### Function with Conditional
**Ruby:**
```ruby
def max(a, b)
  if a > b
    a
  else
    b
  end
end
```

**Go Output:**
```go
func max(a, b interface{}) interface{} {
    if a > b {
        return a
    } else {
        return b
    }
}
```

### Print Statement
**Ruby:**
```ruby
puts "Hello, World!"
```

**Go Output:**
```go
package main

import "fmt"

func main() {
    fmt.Println("Hello, World!")
}
```

### Variables and Assignment
**Ruby:**
```ruby
x = 10
y = 20
sum = x + y
puts sum
```

**Go Output:**
```go
package main

import "fmt"

func main() {
    x := 10
    y := 20
    sum := x + y
    fmt.Println(sum)
}
```

### While Loop
**Ruby:**
```ruby
i = 0
while i < 5
  puts i
  i += 1
end
```

**Go Output:**
```go
package main

import "fmt"

func main() {
    i := 0
    for i < 5 {
        fmt.Println(i)
        i = i + 1
    }
}
```

### Times Block
**Ruby:**
```ruby
5.times do |i|
  puts i
end
```

**Go Output:**
```go
package main

import "fmt"

func main() {
    for i := 0; i < 5; i++ {
        fmt.Println(i)
    }
}
```

### Each Block
**Ruby:**
```ruby
[1, 2, 3].each do |x|
  puts x * 2
end
```

**Go Output:**
```go
package main

import "fmt"

func main() {
    for _, x := range []interface{}{1, 2, 3} {
        fmt.Println(x * 2)
    }
}
```

### Array Operations
**Ruby:**
```ruby
arr = [1, 2, 3]
puts arr.length
puts arr[0]
```

**Go Output:**
```go
package main

import "fmt"

func main() {
    arr := []interface{}{1, 2, 3}
    fmt.Println(len(arr))
    fmt.Println(arr[0])
}
```

### Hash/Map
**Ruby:**
```ruby
person = {name: "Alice", age: 30}
puts person[:name]
```

**Go Output:**
```go
package main

import "fmt"

func main() {
    person := map[interface{}]interface{}{"name": "Alice", "age": 30}
    fmt.Println(person["name"])
}
```

## Complex Examples

### String Interpolation
**Ruby:**
```ruby
name = "Alice"
age = 30
message = "Hello, #{name}! You are #{age} years old."
puts message
```

**Go Output:**
```go
package main

import "fmt"

func main() {
    name := "Alice"
    age := 30
    message := fmt.Sprintf("Hello, %v! You are %d years old.", name, age)
    fmt.Println(message)
}
```

### Multiple Functions with Interpolation
**Ruby:**
```ruby
def greet(name)
  "Hello, #{name}!"
end

def main
  puts greet("World")
end
```

**Go Output:**
```go
package main

import "fmt"

func greet(name interface{}) string {
    return fmt.Sprintf("Hello, %v!", name)
}

func main() {
    fmt.Println(greet("World"))
}
```

### Complex String Interpolation
**Ruby:**
```ruby
x = 10
y = 20
result = "Sum of #{x} and #{y} is #{x + y}"
puts result
```

**Go Output:**
```go
package main

import "fmt"

func main() {
    x := 10
    y := 20
    result := fmt.Sprintf("Sum of %d and %d is %v", x, y, x + y)
    fmt.Println(result)
}
```

### Nested Conditionals
**Ruby:**
```ruby
def check_number(n)
  if n > 0
    puts "positive"
  elsif n < 0
    puts "negative"
  else
    puts "zero"
  end
end
```

**Go Output:**
```go
func checkNumber(n interface{}) {
    if n > 0 {
        fmt.Println("positive")
    } else {
        if n < 0 {
            fmt.Println("negative")
        } else {
            fmt.Println("zero")
        }
    }
}
```

## Testing the Translator

You can test these examples by:

1. Starting the Rails server: `rails server`
2. Opening `http://localhost:3000`
3. Pasting the Ruby code into the input field
4. Clicking "Translate to Go"
5. Reviewing the generated Go code

## Known Limitations

1. **Type Inference**: The translator uses `interface{}` for most types. You may need to manually specify types for better Go code.

2. **String Interpolation**: Complex string interpolation may not translate perfectly. Simple cases work.

3. **Ruby-Specific Features**: 
   - Modules and mixins
   - Metaprogramming
   - Method missing
   - Dynamic method calls
   
   These features don't have direct Go equivalents.

4. **Error Handling**: Ruby's exception handling doesn't directly map to Go's error returns.

5. **Classes**: Ruby classes are converted to structs, but method definitions need additional work.

## Improving Translations

To improve the translations:

1. **Add Type Inference**: Track variable types through the code
2. **Handle More Node Types**: Add support for more Ruby AST node types
3. **Better String Handling**: Improve string interpolation translation
4. **Code Formatting**: Use `gofmt` to format the output
5. **Validation**: Validate that generated Go code compiles
