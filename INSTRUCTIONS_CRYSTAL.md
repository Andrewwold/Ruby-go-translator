# Crystal Language Instructions

## How to Import Libraries

In Crystal, libraries are imported using the `require` statement (just like Ruby!). Crystal uses Shards for dependency management.

### Basic Require Syntax

```crystal
require "json"
require "http/client"
require "db"
```

### Requiring Standard Library

```crystal
require "json"           # JSON parsing
require "http/client"    # HTTP client
require "db"             # Database interface
require "yaml"           # YAML parsing
require "csv"            # CSV handling
```

### Requiring Third-Party Shards

1. **Create shard.yml**:
   ```yaml
   name: my-project
   version: 0.1.0
   
   dependencies:
     kemal:
       github: kemalcr/kemal
       version: ~> 1.0
   ```

2. **Install dependencies**:
   ```bash
   shards install
   ```

3. **Require in your code**:
   ```crystal
   require "kemal"
   ```

### Requiring Local Files

```crystal
require "./my_module"
require "../utils/helpers"
```

## 10 Most Common Crystal Libraries

### 1. **kemal** (Web Framework)
- **Purpose**: Fast web framework
- **Install**: Add to `shard.yml`
- **Use**: Web applications, APIs
- **Example**:
  ```crystal
  require "kemal"
  
  get "/" do
    "Hello World!"
  end
  
  Kemal.run
  ```
- **Documentation**: https://kemalcr.com/

### 2. **lucky** (Full-Stack Framework)
- **Purpose**: Full-stack web framework
- **Install**: `lucky init`
- **Use**: Complete web applications
- **Example**:
  ```crystal
  class Home::Index < BrowserAction
    get "/" do
      render IndexPage
    end
  end
  ```
- **Documentation**: https://luckyframework.org/

### 3. **jennifer** (ORM)
- **Purpose**: Database ORM
- **Install**: Add to `shard.yml`
- **Use**: Database operations, models
- **Example**:
  ```crystal
  require "jennifer/adapter/postgres"
  
  class User < Jennifer::Model::Base
    with_timestamps
  
    mapping(
      id: Primary32,
      name: String
    )
  end
  ```
- **Documentation**: https://github.com/imdrasil/jennifer.cr

### 4. **http/client** (HTTP Client)
- **Purpose**: HTTP requests (standard library)
- **Use**: API calls, HTTP requests
- **Example**:
  ```crystal
  require "http/client"
  
  response = HTTP::Client.get("https://api.example.com")
  puts response.body
  ```
- **Documentation**: Built-in standard library

### 5. **json** (JSON Parsing)
- **Purpose**: JSON handling (standard library)
- **Use**: JSON encoding/decoding
- **Example**:
  ```crystal
  require "json"
  
  json = JSON.parse(%({"name": "Alice", "age": 30}))
  puts json["name"]
  ```
- **Documentation**: Built-in standard library

### 6. **db** (Database Interface)
- **Purpose**: Database interface (standard library)
- **Use**: Database connections, queries
- **Example**:
  ```crystal
  require "db"
  require "pg"
  
  DB.open "postgres://user:password@localhost/dbname" do |db|
    db.exec "SELECT * FROM users"
  end
  ```
- **Documentation**: Built-in standard library

### 7. **redis** (Redis Client)
- **Purpose**: Redis database client
- **Install**: Add to `shard.yml`
- **Use**: Caching, session storage
- **Example**:
  ```crystal
  require "redis"
  
  redis = Redis.new
  redis.set("key", "value")
  puts redis.get("key")
  ```
- **Documentation**: https://github.com/stefanwille/crystal-redis

### 8. **webmock** (HTTP Mocking)
- **Purpose**: HTTP request mocking for tests
- **Install**: Add to `shard.yml`
- **Use**: Testing HTTP requests
- **Example**:
  ```crystal
  require "webmock"
  
  WebMock.stub(:get, "http://example.com")
    .to_return(body: "response")
  ```
- **Documentation**: https://github.com/manastech/webmock.cr

### 9. **spec** (Testing Framework)
- **Purpose**: Testing framework (standard library)
- **Use**: Unit testing, specs
- **Example**:
  ```crystal
  require "spec"
  
  describe "MyClass" do
    it "does something" do
      MyClass.new.should eq(expected)
    end
  end
  ```
- **Documentation**: Built-in standard library

### 10. **yaml** (YAML Parsing)
- **Purpose**: YAML parsing (standard library)
- **Use**: Configuration files, YAML data
- **Example**:
  ```crystal
  require "yaml"
  
  yaml = YAML.parse(File.read("config.yml"))
  puts yaml["database"]["host"]
  ```
- **Documentation**: Built-in standard library

## Most Popular Crystal Frameworks

### 1. **Kemal** (Web Framework)
- **Install**: Add to `shard.yml`
- **Best For**: APIs, microservices, fast web apps
- **Features**: Fast, simple, Sinatra-like
- **Example**:
  ```crystal
  require "kemal"
  
  get "/" do |env|
    "Hello World!"
  end
  
  get "/users/:id" do |env|
    user_id = env.params.url["id"]
    "User #{user_id}"
  end
  
  Kemal.run
  ```

### 2. **Lucky** (Full-Stack Framework)
- **Install**: `lucky init`
- **Best For**: Full-stack web applications
- **Features**: Type-safe, ORM, authentication, admin panel
- **Example**:
  ```crystal
  class Users::Index < BrowserAction
    get "/users" do
      users = UserQuery.new
      render IndexPage, users: users
    end
  end
  ```

### 3. **Amber** (Web Framework)
- **Install**: `amber new my-app`
- **Best For**: Full-stack applications
- **Features**: MVC architecture, generators, CLI
- **Example**:
  ```crystal
  class HomeController < ApplicationController
    def index
      render("index.slang")
    end
  end
  ```

### 4. **Athena** (Web Framework)
- **Install**: Add to `shard.yml`
- **Best For**: RESTful APIs
- **Features**: Dependency injection, validation, serialization
- **Example**:
  ```crystal
  require "athena"
  
  class UserController < ATH::Controller
    @[ARTA::Get("/users/:id")]
    def get_user(id : Int32) : User
      User.find(id)
    end
  end
  ```

### 5. **Grip** (Web Framework)
- **Install**: Add to `shard.yml`
- **Best For**: High-performance APIs
- **Features**: Fast, minimal, router-based
- **Example**:
  ```crystal
  require "grip"
  
  class Api < Grip::Application
    def routes
      get "/", HomeController, as: :index
    end
  end
  
  Api.new.run
  ```

## Dependency Management

### Shards (Package Manager)

**shard.yml**:
```yaml
name: my-project
version: 0.1.0

dependencies:
  kemal:
    github: kemalcr/kemal
    version: ~> 1.0
  
  jennifer:
    github: imdrasil/jennifer.cr
    version: ~> 0.11.0
```

**Install**:
```bash
shards install
```

**Update**:
```bash
shards update
```

### Lock File

Shards creates a `shard.lock` file to lock dependency versions.

## Project Structure

```
my-project/
├── shard.yml          # Dependencies
├── shard.lock         # Locked versions
├── src/
│   ├── my-project.cr  # Main file
│   ├── models/        # Data models
│   ├── controllers/   # Controllers
│   └── views/         # Views
├── spec/             # Tests
└── lib/              # Dependencies (after shards install)
```

## Running Crystal Applications

```bash
# Run directly
crystal run src/my-project.cr

# Build executable
crystal build src/my-project.cr

# Run executable
./my-project

# Run tests
crystal spec

# Compile with optimizations
crystal build --release src/my-project.cr
```

## Common Patterns

### HTTP Server
```crystal
require "http/server"

server = HTTP::Server.new do |context|
  context.response.content_type = "text/plain"
  context.response.print "Hello, World!"
end

server.bind_tcp "0.0.0.0", 8080
server.listen
```

### JSON Handling
```crystal
require "json"

# Parse JSON
json = JSON.parse(%({"name": "Alice", "age": 30}))
puts json["name"]

# Build JSON
json = {
  "name" => "Alice",
  "age" => 30
}
puts json.to_json
```

### Database Connection
```crystal
require "db"
require "pg"

DB.open "postgres://user:password@localhost/dbname" do |db|
  db.query "SELECT * FROM users" do |rs|
    rs.each do
      puts rs.read(String) # name
      puts rs.read(Int32)  # age
    end
  end
end
```

### HTTP Client
```crystal
require "http/client"

response = HTTP::Client.get("https://api.example.com/users")
puts response.status_code
puts response.body
```

### File Operations
```crystal
# Read file
content = File.read("file.txt")

# Write file
File.write("output.txt", "Hello, World!")

# Read lines
File.each_line("file.txt") do |line|
  puts line
end
```

## Crystal vs Ruby

Since Crystal has Ruby-like syntax, many patterns are identical:

- **Same require syntax**: `require "library"`
- **Same block syntax**: `array.each { |x| ... }`
- **Same string interpolation**: `"Hello, #{name}!"`
- **Same method calls**: `array.map`, `array.select`
- **Same control structures**: `if/else/end`, `while/end`

The main difference is Crystal compiles to native code and is statically typed (with type inference).
