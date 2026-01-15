# Go Language Instructions

## How to Import Libraries

In Go, libraries are imported using the `import` statement. Go uses modules and packages for dependency management.

### Basic Import Syntax

```go
import "fmt"
import "net/http"
import "encoding/json"
```

### Multiple Imports

```go
import (
    "fmt"
    "net/http"
    "encoding/json"
)
```

### Importing Third-Party Packages

1. **Initialize a Go module** (if not already done):
   ```bash
   go mod init your-project-name
   ```

2. **Install packages**:
   ```bash
   go get github.com/gin-gonic/gin
   go get github.com/jinzhu/gorm
   ```

3. **Import in your code**:
   ```go
   import (
       "github.com/gin-gonic/gin"
       "github.com/jinzhu/gorm"
   )
   ```

### Package Aliases

```go
import (
    f "fmt"           // Alias 'f' for fmt
    http "net/http"   // Alias 'http' for net/http
)
```

## 10 Most Common Go Libraries

### 1. **fmt** (Standard Library)
- **Purpose**: Formatting and printing
- **Import**: `import "fmt"`
- **Use**: `fmt.Println()`, `fmt.Sprintf()`, `fmt.Printf()`
- **Documentation**: Built-in standard library

### 2. **net/http** (Standard Library)
- **Purpose**: HTTP client and server
- **Import**: `import "net/http"`
- **Use**: Creating HTTP servers, making HTTP requests
- **Documentation**: Built-in standard library

### 3. **encoding/json** (Standard Library)
- **Purpose**: JSON encoding/decoding
- **Import**: `import "encoding/json"`
- **Use**: `json.Marshal()`, `json.Unmarshal()`
- **Documentation**: Built-in standard library

### 4. **database/sql** (Standard Library)
- **Purpose**: Database interface
- **Import**: `import "database/sql"`
- **Use**: Database operations with SQL
- **Documentation**: Built-in standard library

### 5. **strings** (Standard Library)
- **Purpose**: String manipulation
- **Import**: `import "strings"`
- **Use**: `strings.Split()`, `strings.Join()`, `strings.Contains()`
- **Documentation**: Built-in standard library

### 6. **github.com/gin-gonic/gin**
- **Purpose**: Web framework
- **Install**: `go get github.com/gin-gonic/gin`
- **Use**: RESTful APIs, web applications
- **Documentation**: https://github.com/gin-gonic/gin

### 7. **github.com/gorilla/mux**
- **Purpose**: HTTP router and URL matcher
- **Install**: `go get github.com/gorilla/mux`
- **Use**: Advanced routing for web applications
- **Documentation**: https://github.com/gorilla/mux

### 8. **github.com/jinzhu/gorm**
- **Purpose**: ORM (Object-Relational Mapping)
- **Install**: `go get github.com/jinzhu/gorm`
- **Use**: Database operations with structs
- **Documentation**: https://github.com/jinzhu/gorm

### 9. **github.com/lib/pq**
- **Purpose**: PostgreSQL driver
- **Install**: `go get github.com/lib/pq`
- **Use**: PostgreSQL database connections
- **Documentation**: https://github.com/lib/pq

### 10. **github.com/go-redis/redis**
- **Purpose**: Redis client
- **Install**: `go get github.com/go-redis/redis`
- **Use**: Redis caching and data storage
- **Documentation**: https://github.com/go-redis/redis

## Most Popular Go Frameworks

### 1. **Gin** (Web Framework)
- **Install**: `go get github.com/gin-gonic/gin`
- **Best For**: RESTful APIs, microservices
- **Features**: Fast HTTP router, middleware support, JSON validation
- **Example**:
  ```go
  import "github.com/gin-gonic/gin"
  
  func main() {
      r := gin.Default()
      r.GET("/ping", func(c *gin.Context) {
          c.JSON(200, gin.H{"message": "pong"})
      })
      r.Run()
  }
  ```

### 2. **Echo** (Web Framework)
- **Install**: `go get github.com/labstack/echo`
- **Best For**: High-performance web applications
- **Features**: Fast, extensible, middleware support
- **Example**:
  ```go
  import "github.com/labstack/echo"
  
  func main() {
      e := echo.New()
      e.GET("/", func(c echo.Context) error {
          return c.String(200, "Hello, World!")
      })
      e.Start(":8080")
  }
  ```

### 3. **Fiber** (Web Framework)
- **Install**: `go get github.com/gofiber/fiber`
- **Best For**: Express.js-like API in Go
- **Features**: Fast, inspired by Express.js, middleware support
- **Example**:
  ```go
  import "github.com/gofiber/fiber"
  
  func main() {
      app := fiber.New()
      app.Get("/", func(c *fiber.Ctx) error {
          return c.SendString("Hello, World!")
      })
      app.Listen(":3000")
  }
  ```

### 4. **Beego** (Full-Stack Framework)
- **Install**: `go get github.com/astaxie/beego`
- **Best For**: Full-stack web applications
- **Features**: MVC architecture, ORM, session management
- **Example**:
  ```go
  import "github.com/astaxie/beego"
  
  func main() {
      beego.Run()
  }
  ```

### 5. **GORM** (ORM Framework)
- **Install**: `go get gorm.io/gorm`
- **Best For**: Database operations
- **Features**: ORM, migrations, associations
- **Example**:
  ```go
  import "gorm.io/gorm"
  
  type User struct {
      ID   uint
      Name string
  }
  
  db, _ := gorm.Open(sqlite.Open("test.db"), &gorm.Config{})
  db.AutoMigrate(&User{})
  ```

## Dependency Management

### Go Modules

Go uses modules for dependency management. Create a `go.mod` file:

```bash
go mod init your-project
```

### Installing Dependencies

```bash
go get package-name
go get github.com/user/repo
```

### Updating Dependencies

```bash
go get -u package-name
go mod tidy
```

### Vendor Directory

```bash
go mod vendor
```

## Project Structure

```
project/
├── go.mod          # Module definition
├── go.sum          # Dependency checksums
├── main.go         # Main application file
├── handlers/       # HTTP handlers
├── models/         # Data models
└── utils/          # Utility functions
```

## Running Go Applications

```bash
# Run directly
go run main.go

# Build binary
go build

# Install
go install

# Run tests
go test
```

## Common Patterns

### HTTP Server
```go
import (
    "fmt"
    "net/http"
)

func handler(w http.ResponseWriter, r *http.Request) {
    fmt.Fprintf(w, "Hello, World!")
}

func main() {
    http.HandleFunc("/", handler)
    http.ListenAndServe(":8080", nil)
}
```

### JSON Handling
```go
import (
    "encoding/json"
    "fmt"
)

type Person struct {
    Name string `json:"name"`
    Age  int    `json:"age"`
}

func main() {
    p := Person{Name: "Alice", Age: 30}
    jsonData, _ := json.Marshal(p)
    fmt.Println(string(jsonData))
}
```

### Database Connection
```go
import (
    "database/sql"
    _ "github.com/lib/pq"
)

func main() {
    db, err := sql.Open("postgres", "user=postgres dbname=mydb")
    if err != nil {
        panic(err)
    }
    defer db.Close()
}
```
