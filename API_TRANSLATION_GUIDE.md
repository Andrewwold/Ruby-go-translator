# API Call Translation Guide

This document explains how Ruby API/HTTP calls are translated to Go.

## Supported Ruby HTTP Libraries

The translator recognizes and translates calls from:

- **RestClient**: `RestClient.get(url, options)`
- **HTTParty**: `HTTParty.get(url, options)`
- **Net::HTTP**: `Net::HTTP.get(uri)`
- **Direct method calls**: `get(url)`, `post(url, body)`, etc.

## Translation Examples

### Basic GET Request

**Ruby:**
```ruby
require 'rest-client'

response = RestClient.get('https://api.example.com/users')
puts response.body
```

**Go Output:**
```go
package main

import (
    "bytes"
    "encoding/json"
    "fmt"
    "io"
    "net/http"
)

func makeGetRequest(url string, body []byte, headers map[string]string) (*http.Response, error) {
    req, err := http.NewRequest("GET", url, bytes.NewBuffer(body))
    if err != nil {
        return nil, err
    }
    
    for key, value := range headers {
        req.Header.Set(key, value)
    }
    
    client := &http.Client{}
    return client.Do(req)
}

func main() {
    resp, err := makeGetRequest("https://api.example.com/users", nil, map[string]string{})
    if err != nil {
        return nil, err
    }
    defer resp.Body.Close()
    
    body, err := io.ReadAll(resp.Body)
    if err != nil {
        return nil, err
    }
    
    fmt.Println(string(body))
}
```

### POST Request with Headers and Body

**Ruby:**
```ruby
require 'rest-client'

response = RestClient.post(
  'https://api.example.com/users',
  { name: 'John', email: 'john@example.com' }.to_json,
  { content_type: :json, accept: :json }
)
```

**Go Output:**
```go
package main

import (
    "bytes"
    "encoding/json"
    "fmt"
    "io"
    "net/http"
)

func makePostRequest(url string, body []byte, headers map[string]string) (*http.Response, error) {
    req, err := http.NewRequest("POST", url, bytes.NewBuffer(body))
    if err != nil {
        return nil, err
    }
    
    for key, value := range headers {
        req.Header.Set(key, value)
    }
    
    client := &http.Client{}
    return client.Do(req)
}

func main() {
    data := map[string]interface{}{
        "name": "John",
        "email": "john@example.com",
    }
    jsonData, _ := json.Marshal(data)
    
    headers := map[string]string{
        "Content-Type": "application/json",
        "Accept": "application/json",
    }
    
    resp, err := makePostRequest("https://api.example.com/users", jsonData, headers)
    if err != nil {
        return nil, err
    }
    defer resp.Body.Close()
    
    body, err := io.ReadAll(resp.Body)
    if err != nil {
        return nil, err
    }
    
    fmt.Println(string(body))
}
```

### PUT Request

**Ruby:**
```ruby
RestClient.put('https://api.example.com/users/1', { name: 'Jane' }.to_json)
```

**Go Output:**
```go
resp, err := makePutRequest("https://api.example.com/users/1", jsonData, headers)
```

### DELETE Request

**Ruby:**
```ruby
RestClient.delete('https://api.example.com/users/1')
```

**Go Output:**
```go
resp, err := makeDeleteRequest("https://api.example.com/users/1", nil, headers)
```

## Options Hash Translation

Ruby HTTP libraries often use an options hash for headers, query parameters, etc.:

**Ruby:**
```ruby
RestClient.get(
  'https://api.example.com/users',
  headers: { 'Authorization' => 'Bearer token123' }
)
```

**Go:**
```go
headers := map[string]string{
    "Authorization": "Bearer token123",
}
resp, err := makeGetRequest("https://api.example.com/users", nil, headers)
```

## Response Handling

### JSON Parsing

**Ruby:**
```ruby
response = RestClient.get('https://api.example.com/users')
users = JSON.parse(response.body)
```

**Go:**
```go
resp, err := makeGetRequest("https://api.example.com/users", nil, headers)
// ... error handling ...
body, err := io.ReadAll(resp.Body)

var users []interface{}
err = json.Unmarshal(body, &users)
```

### Status Code Checking

**Ruby:**
```ruby
response = RestClient.get(url)
if response.code == 200
  puts "Success"
end
```

**Go:**
```go
resp, err := makeGetRequest(url, nil, headers)
if err != nil {
    // handle error
}
if resp.StatusCode == 200 {
    fmt.Println("Success")
}
```

## Advanced Patterns

### With Authentication

**Ruby:**
```ruby
RestClient.get(
  url,
  headers: {
    'Authorization' => "Bearer #{token}",
    'Content-Type' => 'application/json'
  }
)
```

**Go:**
```go
headers := map[string]string{
    "Authorization": fmt.Sprintf("Bearer %s", token),
    "Content-Type": "application/json",
}
resp, err := makeGetRequest(url, nil, headers)
```

### With Query Parameters

**Ruby:**
```ruby
RestClient.get('https://api.example.com/users', params: { page: 1, limit: 10 })
```

**Go:**
```go
import "net/url"

params := url.Values{}
params.Add("page", "1")
params.Add("limit", "10")
fullURL := fmt.Sprintf("https://api.example.com/users?%s", params.Encode())
resp, err := makeGetRequest(fullURL, nil, headers)
```

## Limitations

1. **Library-Specific Features**: Some Ruby HTTP libraries have unique features that don't translate directly
2. **Authentication Helpers**: OAuth, Basic Auth helpers need manual translation
3. **Request/Response Middleware**: Ruby middleware patterns need custom Go implementations
4. **Async Requests**: Ruby's async HTTP patterns need Go goroutines
5. **Streaming**: Large file downloads/uploads may need special handling

## Best Practices

1. **Error Handling**: Always check `err` after HTTP calls in Go
2. **Resource Cleanup**: Use `defer resp.Body.Close()` to prevent leaks
3. **Context**: Use `context.Context` for timeouts and cancellation
4. **JSON**: Use structs instead of `interface{}` for type safety
5. **HTTP Client Reuse**: Create a single `http.Client` and reuse it

## Future Enhancements

- Support for more Ruby HTTP libraries
- Automatic query parameter handling
- Better JSON struct generation
- Context support for timeouts
- Request/response logging
- Retry logic translation
