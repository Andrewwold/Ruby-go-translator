# Ruby Method to Go Translation Reference

This document lists all Ruby methods that are currently translated and their Go equivalents.

## Random Number Generation

| Ruby | Go | Notes |
|------|-----|-------|
| `rand` | `rand.Int()` | Requires `math/rand` and `time` imports |
| `rand(n)` | `rand.Intn(n)` | Random integer from 0 to n-1 |
| `n.rand` | `rand.Intn(n)` | When called on a number |

## Array Methods

| Ruby | Go | Notes |
|------|-----|-------|
| `array.length` | `len(array)` | Built-in Go function |
| `array.size` | `len(array)` | Same as length |
| `array.first` | `array[0]` | First element |
| `array.first(n)` | `array[:n]` | First n elements |
| `array.last` | `array[len(array)-1]` | Last element |
| `array.last(n)` | `array[len(array)-n:]` | Last n elements |
| `array.reverse` | `reverseArray(array)` | Helper function |
| `array.join` | `strings.Join(array, "")` | Join with empty string |
| `array.join(sep)` | `strings.Join(array, sep)` | Join with separator |
| `array.include?(item)` | `contains(array, item)` | Check membership |
| `array.empty?` | `len(array) == 0` | Check if empty |
| `array.push(item)` | `array = append(array, item)` | Add to end |
| `array << item` | `array = append(array, item)` | Shorthand push |
| `array.pop` | `array[len(array)-1]` | Remove and return last |
| `array.shift` | `array[0]` | Remove and return first |
| `array.unshift(item)` | `array = append([]interface{}{item}, array...)` | Add to beginning |
| `array.sort` | `sort.Slice(array, ...)` | Sort array |
| `array.uniq` | `unique(array)` | Remove duplicates |
| `array.compact` | `compact(array)` | Remove nils |

## Array Transformations (with blocks)

| Ruby | Go | Notes |
|------|-----|-------|
| `array.map { \|x\| ... }` | `for i, x := range array { result[i] = ... }` | Transform elements |
| `array.select { \|x\| ... }` | `for _, x := range array { if ... { result = append(result, x) } }` | Filter elements |
| `array.reject { \|x\| ... }` | `for _, x := range array { if !(...) { result = append(result, x) } }` | Filter out elements |
| `array.each { \|x\| ... }` | `for _, x := range array { ... }` | Iterate over elements |
| `n.times { \|i\| ... }` | `for i := 0; i < n; i++ { ... }` | Iterate n times |

## String Methods

| Ruby | Go | Notes |
|------|-----|-------|
| `string.upcase` | `strings.ToUpper(string)` | Convert to uppercase |
| `string.downcase` | `strings.ToLower(string)` | Convert to lowercase |
| `string.capitalize` | `strings.Title(strings.ToLower(string))` | Capitalize first letter |
| `string.split` | `strings.Fields(string)` | Split on whitespace |
| `string.split(sep)` | `strings.Split(string, sep)` | Split on separator |
| `string.strip` | `strings.TrimSpace(string)` | Remove leading/trailing whitespace |
| `string.lstrip` | `strings.TrimLeft(string, " ")` | Remove leading whitespace |
| `string.rstrip` | `strings.TrimRight(string, " ")` | Remove trailing whitespace |
| `string.gsub(pattern, replacement)` | `regexp.MustCompile(pattern).ReplaceAllString(string, replacement)` | Global substitution |
| `string.sub(pattern, replacement)` | `regexp.MustCompile(pattern).ReplaceAllString(string, replacement)` | First substitution |
| `string.reverse` | `reverseString(string)` | Reverse string |
| `string.include?(substr)` | `strings.Contains(string, substr)` | Check if contains substring |
| `string.length` | `len(string)` | String length |

## Type Conversions

| Ruby | Go | Notes |
|------|-----|-------|
| `value.to_i` | `strconv.Atoi(value)` | Convert to integer |
| `value.to_s` | `fmt.Sprintf("%v", value)` | Convert to string |
| `value.to_f` | `strconv.ParseFloat(value, 64)` | Convert to float64 |

## Hash/Map Methods

| Ruby | Go | Notes |
|------|-----|-------|
| `hash.keys` | `getKeys(hash)` | Get all keys |
| `hash.values` | `getValues(hash)` | Get all values |
| `hash.has_key?(key)` | `_, ok := hash[key]; ok` | Check if key exists |
| `hash.key?(key)` | `_, ok := hash[key]; ok` | Same as has_key? |
| `hash.merge(other)` | `mergeMaps(hash, other)` | Merge two maps |
| `hash.merge!(other)` | `mergeMaps(hash, other)` | In-place merge |

## I/O Methods

| Ruby | Go | Notes |
|------|-----|-------|
| `puts value` | `fmt.Println(value)` | Print with newline |
| `print value` | `fmt.Print(value)` | Print without newline |

## HTTP/API Methods

| Ruby | Go | Notes |
|------|-----|-------|
| `RestClient.get(url)` | `makeGetRequest(url, nil, headers)` | HTTP GET request |
| `RestClient.post(url, body)` | `makePostRequest(url, body, headers)` | HTTP POST request |
| `RestClient.put(url, body)` | `makePutRequest(url, body, headers)` | HTTP PUT request |
| `RestClient.delete(url)` | `makeDeleteRequest(url, nil, headers)` | HTTP DELETE request |
| `RestClient.patch(url, body)` | `makePatchRequest(url, body, headers)` | HTTP PATCH request |

## Operators

| Ruby | Go | Notes |
|------|-----|-------|
| `a + b` | `a + b` | Addition |
| `a - b` | `a - b` | Subtraction |
| `a * b` | `a * b` | Multiplication |
| `a / b` | `a / b` | Division |
| `a % b` | `a % b` | Modulo |
| `a == b` | `a == b` | Equality |
| `a != b` | `a != b` | Inequality |
| `a < b` | `a < b` | Less than |
| `a > b` | `a > b` | Greater than |
| `a <= b` | `a <= b` | Less than or equal |
| `a >= b` | `a >= b` | Greater than or equal |
| `array[index]` | `array[index]` | Array/string indexing |

## Notes

1. **Type Inference**: Many methods return `interface{}` because Ruby is dynamically typed. You may need to add type assertions in Go.

2. **Helper Functions**: Some operations require helper functions that are automatically generated:
   - `reverseString()` - String reversal
   - `reverseArray()` - Array reversal
   - `getKeys()` - Map keys extraction
   - `getValues()` - Map values extraction
   - `mergeMaps()` - Map merging
   - `unique()` - Array deduplication
   - `compact()` - Remove nils from array

3. **Imports**: The translator automatically adds required imports:
   - `fmt` - Formatting and printing
   - `strings` - String operations
   - `strconv` - Type conversions
   - `regexp` - Regular expressions
   - `sort` - Sorting
   - `math/rand` - Random numbers
   - `net/http` - HTTP requests
   - `io` - I/O operations
   - `bytes` - Byte operations
   - `encoding/json` - JSON handling

4. **Block Handling**: Methods that take blocks (like `map`, `select`, `each`) are converted to appropriate Go loops or function calls.

5. **Error Handling**: Ruby methods that can fail (like `to_i`, `to_f`) return tuples in Go `(value, error)` that need to be handled.
