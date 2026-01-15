# Code Examples Library
# Pre-populated Ruby code examples for common patterns

class CodeExamples
  EXAMPLES = {
    loops: {
      name: "Loops",
      description: "Iterating over arrays and ranges",
      code: <<~RUBY
        # Simple loop
        (1..5).each do |i|
          puts i
        end
        
        # Array iteration
        numbers = [1, 2, 3, 4, 5]
        numbers.each do |num|
          puts num * 2
        end
        
        # While loop
        i = 0
        while i < 5
          puts i
          i += 1
        end
      RUBY
    },
    conditionals: {
      name: "Conditionals",
      description: "If/else statements and case expressions",
      code: <<~RUBY
        # If/else
        age = 25
        if age >= 18
          puts "Adult"
        else
          puts "Minor"
        end
        
        # Case statement
        grade = "A"
        case grade
        when "A"
          puts "Excellent"
        when "B"
          puts "Good"
        else
          puts "Keep trying"
        end
        
        # Ternary operator
        status = age >= 18 ? "adult" : "minor"
        puts status
      RUBY
    },
    functions: {
      name: "Functions",
      description: "Method definitions and calls",
      code: <<~RUBY
        # Simple function
        def greet(name)
          "Hello, " + name + "!"
        end
        
        puts greet("World")
        
        # Function with multiple parameters
        def add(a, b)
          a + b
        end
        
        result = add(5, 3)
        puts result
        
        # Function with default parameters
        def greet(name, greeting = "Hello")
          greeting + ", " + name + "!"
        end
        
        puts greet("Alice")
        puts greet("Bob", "Hi")
      RUBY
    },
    classes: {
      name: "Classes",
      description: "Class definitions and object-oriented patterns",
      code: <<~RUBY
        # Simple class
        class Person
          def initialize(name, age)
            @name = name
            @age = age
          end
          
          def introduce
            "Hi, I'm " + @name.to_s + " and I'm " + @age.to_s + " years old"
          end
        end
        
        person = Person.new("Alice", 30)
        puts person.introduce
        
        # Class with methods
        class Calculator
          def add(a, b)
            a + b
          end
          
          def multiply(a, b)
            a * b
          end
        end
        
        calc = Calculator.new
        puts calc.add(5, 3)
        puts calc.multiply(4, 7)
      RUBY
    },
    arrays: {
      name: "Arrays",
      description: "Array operations and methods",
      code: <<~RUBY
        # Array creation and manipulation
        numbers = [1, 2, 3, 4, 5]
        
        # Map
        doubled = numbers.map { |n| n * 2 }
        puts doubled
        
        # Select/Filter
        evens = numbers.select { |n| n.even? }
        puts evens
        
        # Reduce
        sum = numbers.reduce(0) { |acc, n| acc + n }
        puts sum
        
        # Array methods
        puts numbers.length
        puts numbers.first
        puts numbers.last
        puts numbers.reverse
      RUBY
    },
    hashes: {
      name: "Hashes",
      description: "Hash/dictionary operations",
      code: <<~RUBY
        # Hash creation
        person = {
          name: "Alice",
          age: 30,
          city: "New York"
        }
        
        # Access values
        puts person[:name]
        puts person[:age]
        
        # Iterate over hash
        person.each do |key, value|
          puts key.to_s + ": " + value.to_s
        end
        
        # Hash methods
        puts person.keys
        puts person.values
        puts person.has_key?(:name)
      RUBY
    },
    strings: {
      name: "Strings",
      description: "String operations and interpolation",
      code: <<~RUBY
        # String interpolation
        name = "World"
        greeting = "Hello, " + name + "!"
        puts greeting
        
        # String methods
        text = "hello world"
        puts text.upcase
        puts text.capitalize
        puts text.reverse
        puts text.length
        
        # String concatenation
        first = "Hello"
        second = "World"
        combined = first + " " + second
        puts combined
      RUBY
    },
    api_calls: {
      name: "API Calls",
      description: "HTTP requests and API interactions",
      code: <<~RUBY
        # RestClient example
        require 'rest-client'
        
        response = RestClient.get('https://api.example.com/data')
        puts response.body
        
        # POST request with headers
        response = RestClient.post(
          'https://api.example.com/users',
          { name: "Alice", age: 30 }.to_json,
          { content_type: :json, accept: :json }
        )
        puts response.code
        
        # HTTParty example
        require 'httparty'
        response = HTTParty.get('https://api.example.com/data')
        puts response.body
      RUBY
    },
    error_handling: {
      name: "Error Handling",
      description: "Try/catch and error handling patterns",
      code: <<~RUBY
        # Basic error handling
        begin
          result = 10 / 0
        rescue ZeroDivisionError => e
          puts "Error: " + e.message
        end
        
        # Multiple rescue clauses
        begin
          # some code
        rescue ArgumentError => e
          puts "Argument error: " + e.message
        rescue StandardError => e
          puts "General error: " + e.message
        ensure
          puts "This always runs"
        end
      RUBY
    },
    simple_hello: {
      name: "Hello World",
      description: "Simple hello world example",
      code: <<~RUBY
        puts "Hello, World!"
      RUBY
    }
  }.freeze

  def self.all
    EXAMPLES
  end

  def self.get(category)
    EXAMPLES[category.to_sym]
  end

  def self.categories
    EXAMPLES.keys
  end

  def self.list_for_display
    result = []
    EXAMPLES.each_pair do |example_key, example_data|
      result << {
        id: example_key,
        name: example_data[:name],
        description: example_data[:description],
        code: example_data[:code]
      }
    end
    result
  end
end
