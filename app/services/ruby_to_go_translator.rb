# Ruby to Go AST Translator
# This class handles the actual translation of Ruby AST nodes to Go code

require 'set'

class RubyToGoTranslator
  def initialize
    @go_code = []
    @indent_level = 0
    @imports = Set.new(['fmt'])
    @functions = []
    @in_function = false
    @current_function_body = []
  end

  def translate(ast)
    return "package main\n\nimport \"fmt\"\n\nfunc main() {\n}\n" if ast.nil?

    @go_code = []
    @indent_level = 0
    @imports = Set.new(['fmt'])
    @functions = []
    @in_function = false

    process_node(ast)

    generate_final_code
  end

  private

  def process_node(node)
    return if node.nil?

    case node.type
    when :begin
      process_begin(node)
    when :def
      process_def(node)
    when :send
      process_send(node)
    when :if
      process_if(node)
    when :while, :until
      process_loop(node)
    when :return
      process_return(node)
    when :lvar, :ivar, :cvar, :gvar
      process_variable(node)
    when :int, :float
      process_number(node)
    when :str, :dstr
      process_string(node)
    when :true, :false
      process_boolean(node)
    when :nil
      process_nil(node)
    when :block
      process_block(node)
    when :class
      process_class(node)
    when :module
      process_module(node)
    when :const
      process_constant(node)
    when :casgn, :lvasgn, :ivasgn
      process_assignment(node)
    when :array
      process_array(node)
    when :hash
      process_hash(node)
    else
      # Fallback for unhandled node types
      add_code("// TODO: Unhandled node type: #{node.type}")
    end
  end

  def process_begin(node)
    node.children.each { |child| process_node(child) }
  end

  def process_def(node)
    method_name = node.children[0].to_s
    args = node.children[1] || []
    body = node.children[2]

    # Extract arguments
    arg_list = extract_arguments(args)
    
    # Determine return type (simplified - assumes int for now)
    return_type = infer_return_type(body) || "interface{}"

    # Process function body first
    old_in_function = @in_function
    old_go_code = @go_code.dup
    old_indent = @indent_level
    @go_code = []
    @in_function = true
    @indent_level = 1

    if body
      process_node(body)
    end

    body_code = @go_code.join("\n")
    
    func_code = []
    func_code << "func #{method_name}(#{arg_list}) #{return_type} {"
    func_code << body_code if body_code.length > 0
    func_code << "}"
    
    @functions << {
      name: method_name,
      args: arg_list,
      return_type: return_type,
      code: func_code.join("\n")
    }

    # Restore state
    @go_code = old_go_code
    @in_function = old_in_function
    @indent_level = old_indent
  end

  def process_send(node)
    receiver, method_name, *args = node.children

    # Check for API/HTTP calls first
    if is_api_call?(receiver, method_name)
      return process_api_call(node, receiver, method_name, args)
    end

    case method_name
    when :puts, :print
      @imports.add('fmt')
      args_str = args.map { |arg| process_node_to_string(arg) }.join(", ")
      add_code("fmt.Println(#{args_str})")
    when :+
      left = process_node_to_string(receiver)
      right = process_node_to_string(args[0])
      return "#{left} + #{right}"
    when :-, :*, :/, :%, :==, :!=, :<, :>, :<=, :>=
      left = process_node_to_string(receiver)
      right = process_node_to_string(args[0])
      op = method_name == :== ? "==" : method_name.to_s
      return "#{left} #{op} #{right}"
    when :[]
      receiver_str = process_node_to_string(receiver)
      index_str = process_node_to_string(args[0])
      return "#{receiver_str}[#{index_str}]"
    when :length, :size
      receiver_str = process_node_to_string(receiver)
      return "len(#{receiver_str})"
    # Random number generation
    when :rand
      @imports.add('math/rand')
      @imports.add('time')
      if receiver.nil?
        # rand -> rand.Int()
        return "rand.Int()"
      elsif args.empty?
        # n.rand -> rand.Intn(n)
        n = process_node_to_string(receiver)
        return "rand.Intn(#{n})"
      else
        # rand(max) -> rand.Intn(max)
        max = process_node_to_string(args[0])
        return "rand.Intn(#{max})"
      end
    # Array/String methods
    when :reverse
      receiver_str = process_node_to_string(receiver)
      # Check if it's a string literal or variable that might be a string
      if receiver_str.start_with?('"') || receiver_str.match?(/^"[^"]*"$/)
        return "reverseString(#{receiver_str})"
      else
        # Assume array - use helper function
        return "reverseArray(#{receiver_str})"
      end
    when :map, :collect
      # If called with a block, it will be handled in process_block
      # Otherwise, this is a placeholder
      receiver_str = process_node_to_string(receiver)
      return "mapArray(#{receiver_str})"
    when :select, :find_all
      receiver_str = process_node_to_string(receiver)
      return "filterArray(#{receiver_str})"
    when :reject
      receiver_str = process_node_to_string(receiver)
      return "rejectArray(#{receiver_str})"
    when :first
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}[0]"
      else
        n = process_node_to_string(args[0])
        return "#{receiver_str}[:#{n}]"
      end
    when :last
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}[len(#{receiver_str})-1]"
      else
        n = process_node_to_string(args[0])
        return "#{receiver_str}[len(#{receiver_str})-#{n}:]"
      end
    when :join
      receiver_str = process_node_to_string(receiver)
      @imports.add('strings')
      if args.empty?
        return "strings.Join(#{receiver_str}, \"\")"
      else
        separator = process_node_to_string(args[0])
        return "strings.Join(#{receiver_str}, #{separator})"
      end
    when :include?
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      @imports.add('strings')
      # Check if it's a string or array
      return "strings.Contains(#{receiver_str}, #{value})"
    when :empty?
      receiver_str = process_node_to_string(receiver)
      return "len(#{receiver_str}) == 0"
    # String methods
    when :upcase, :downcase, :capitalize
      receiver_str = process_node_to_string(receiver)
      @imports.add('strings')
      case method_name
      when :upcase
        return "strings.ToUpper(#{receiver_str})"
      when :downcase
        return "strings.ToLower(#{receiver_str})"
      when :capitalize
        return "strings.Title(strings.ToLower(#{receiver_str}))"
      end
    when :split
      receiver_str = process_node_to_string(receiver)
      @imports.add('strings')
      if args.empty?
        return "strings.Fields(#{receiver_str})"
      else
        separator = process_node_to_string(args[0])
        return "strings.Split(#{receiver_str}, #{separator})"
      end
    when :strip, :lstrip, :rstrip
      receiver_str = process_node_to_string(receiver)
      @imports.add('strings')
      case method_name
      when :strip
        return "strings.TrimSpace(#{receiver_str})"
      when :lstrip
        return "strings.TrimLeft(#{receiver_str}, \" \")"
      when :rstrip
        return "strings.TrimRight(#{receiver_str}, \" \")"
      end
    when :gsub, :sub
      receiver_str = process_node_to_string(receiver)
      @imports.add('strings')
      @imports.add('regexp')
      pattern = process_node_to_string(args[0])
      replacement = process_node_to_string(args[1])
      if method_name == :gsub
        return "regexp.MustCompile(#{pattern}).ReplaceAllString(#{receiver_str}, #{replacement})"
      else
        return "regexp.MustCompile(#{pattern}).ReplaceAllString(#{receiver_str}, #{replacement})"
      end
    # Type conversions
    when :to_i, :to_int
      receiver_str = process_node_to_string(receiver)
      @imports.add('strconv')
      return "strconv.Atoi(#{receiver_str})"
    when :to_s, :to_str
      receiver_str = process_node_to_string(receiver)
      @imports.add('fmt')
      return "fmt.Sprintf(\"%v\", #{receiver_str})"
    when :to_f, :to_float
      receiver_str = process_node_to_string(receiver)
      @imports.add('strconv')
      return "strconv.ParseFloat(#{receiver_str}, 64)"
    # Array operations
    when :push, :<<
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{receiver_str} = append(#{receiver_str}, #{value})"
    when :pop
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}[len(#{receiver_str})-1]"
    when :shift
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}[0]"
    when :unshift
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{receiver_str} = append([]interface{}{#{value}}, #{receiver_str}...)"
    when :sort
      receiver_str = process_node_to_string(receiver)
      @imports.add('sort')
      return "sort.Slice(#{receiver_str}, func(i, j int) bool { return #{receiver_str}[i] < #{receiver_str}[j] })"
    when :uniq, :uniq!
      receiver_str = process_node_to_string(receiver)
      # Go doesn't have built-in uniq, would need custom function
      return "unique(#{receiver_str})"
    when :compact
      receiver_str = process_node_to_string(receiver)
      # Remove nils from array
      return "compact(#{receiver_str})"
    # Hash/Map methods
    when :keys
      receiver_str = process_node_to_string(receiver)
      return "getKeys(#{receiver_str})"
    when :values
      receiver_str = process_node_to_string(receiver)
      return "getValues(#{receiver_str})"
    when :has_key?, :key?
      receiver_str = process_node_to_string(receiver)
      key = process_node_to_string(args[0])
      return "_, ok := #{receiver_str}[#{key}]; ok"
    when :merge, :merge!
      receiver_str = process_node_to_string(receiver)
      other = process_node_to_string(args[0])
      return "mergeMaps(#{receiver_str}, #{other})"
    else
      # Generic method call
      receiver_str = receiver ? "#{process_node_to_string(receiver)}." : ""
      args_str = args.map { |arg| process_node_to_string(arg) }.join(", ")
      return "#{receiver_str}#{method_name}(#{args_str})"
    end
  end

  def process_if(node)
    condition, true_branch, false_branch = node.children

    cond_str = process_node_to_string(condition)
    
    add_code("if #{cond_str} {")
    @indent_level += 1
    process_node(true_branch) if true_branch
    @indent_level -= 1
    
    if false_branch
      add_code("} else {")
      @indent_level += 1
      process_node(false_branch)
      @indent_level -= 1
    end
    
    add_code("}")
  end

  def process_loop(node)
    condition, body = node.children
    loop_type = node.type == :while ? "for" : "for !"
    
    cond_str = process_node_to_string(condition)
    
    add_code("#{loop_type}(#{cond_str}) {")
    @indent_level += 1
    process_node(body) if body
    @indent_level -= 1
    add_code("}")
  end

  def process_return(node)
    value = node.children[0]
    if value
      value_str = process_node_to_string(value)
      add_code("return #{value_str}")
    else
      add_code("return")
    end
  end

  def process_variable(node)
    var_name = node.children[0].to_s
    # Convert Ruby naming to Go naming (snake_case to camelCase)
    go_name = snake_to_camel(var_name)
    go_name
  end

  def process_number(node)
    node.children[0].to_s
  end

  def process_string(node)
    if node.type == :dstr
      # Interpolated string - convert to fmt.Sprintf
      @imports.add('fmt')
      return process_interpolated_string(node)
    else
      # Regular string literal
      escaped = escape_string(node.children[0])
      "\"#{escaped}\""
    end
  end

  def process_interpolated_string(node)
    # A :dstr node has children that alternate between:
    # - :str nodes (literal string parts)
    # - Other nodes (interpolated expressions)
    
    format_parts = []
    format_args = []
    
    node.children.each do |child|
      if child.type == :str
        # Literal string part - escape for Go string literal
        escaped = escape_string_for_go_string(child.children[0])
        format_parts << escaped
      else
        # Interpolated expression - determine format verb and add argument
        format_verb = infer_format_verb(child)
        format_parts << format_verb
        format_args << process_node_to_string(child)
      end
    end
    
    # Build the format string (this will be inside a Go string literal)
    format_string = format_parts.join('')
    
    if format_args.empty?
      # No interpolation, just return the string
      "\"#{format_string}\""
    else
      # Build fmt.Sprintf call - escape the format string for Go string literal
      escaped_format = escape_string_for_go_string(format_string)
      args_str = format_args.join(", ")
      "fmt.Sprintf(\"#{escaped_format}\", #{args_str})"
    end
  end

  def infer_format_verb(node)
    # Infer the appropriate format verb based on the node type
    case node.type
    when :int
      "%d"
    when :float
      "%f"
    when :str, :dstr
      "%s"
    when :true, :false
      "%t"
    when :lvar, :ivar, :cvar, :gvar
      # Variable - use %v (generic) since we don't know the type
      "%v"
    when :send
      # Method call - check if it returns a specific type
      method_name = node.children[1]
      case method_name
      when :to_i, :to_int
        "%d"
      when :to_f, :to_float
        "%f"
      when :to_s, :to_str
        "%s"
      else
        "%v"
      end
    else
      # Default to %v for unknown types
      "%v"
    end
  end

  def escape_string(str)
    # Escape special characters for Go string literals
    escape_string_for_go_string(str)
  end

  def escape_string_for_go_string(str)
    # Escape special characters for Go string literals
    # This handles strings that will be inside Go string literals
    str.to_s.gsub('\\', '\\\\')
       .gsub('"', '\\"')
       .gsub("\n", '\\n')
       .gsub("\t", '\\t')
       .gsub("\r", '\\r')
  end

  def process_boolean(node)
    node.type == :true ? "true" : "false"
  end

  def process_nil(node)
    "nil"
  end

  def process_block(node)
    # Ruby blocks - convert to Go anonymous functions or loops
    send_node, args, body = node.children
    
    if send_node&.type == :send
      method_name = send_node.children[1]
      case method_name
      when :times
        # n.times { } -> for i := 0; i < n; i++ { }
        n = process_node_to_string(send_node.children[0])
        add_code("for i := 0; i < #{n}; i++ {")
        @indent_level += 1
        process_node(body) if body
        @indent_level -= 1
        add_code("}")
        return
      when :each
        # array.each { |x| } -> for _, x := range array { }
        array = process_node_to_string(send_node.children[0])
        var_name = args.children[0].to_s if args&.children&.[](0)
        var_name ||= "item"
        go_var = snake_to_camel(var_name)
        add_code("for _, #{go_var} := range #{array} {")
        @indent_level += 1
        process_node(body) if body
        @indent_level -= 1
        add_code("}")
        return
      when :map, :collect
        return process_block_transform(node, send_node, args, body, "map")
      when :select, :find_all
        return process_block_transform(node, send_node, args, body, "filter")
      when :reject
        return process_block_transform(node, send_node, args, body, "reject")
      end
    end
    
    # Generic block - convert to anonymous function
    add_code("func() {")
    @indent_level += 1
    process_node(body) if body
    @indent_level -= 1
    add_code("}()")
  end

  def process_class(node)
    # Ruby classes -> Go structs (simplified)
    class_name = node.children[0].children[0].to_s
    body = node.children[2]
    
    add_code("type #{class_name} struct {")
    @indent_level += 1
    # Extract instance variables from body
    process_node(body) if body
    @indent_level -= 1
    add_code("}")
  end

  def process_module(node)
    # Ruby modules - convert to Go packages or interfaces
    module_name = node.children[0].children[0].to_s
    add_code("// Module: #{module_name}")
    process_node(node.children[1]) if node.children[1]
  end

  def process_constant(node)
    node.children[0].to_s
  end

  def process_assignment(node)
    var_name = node.children[0].to_s
    value = node.children[1]
    
    go_var = snake_to_camel(var_name)
    value_str = process_node_to_string(value)
    
    # Determine if it's a declaration or assignment
    if node.type == :lvasgn && !@in_function
      add_code("#{go_var} := #{value_str}")
    else
      add_code("#{go_var} = #{value_str}")
    end
  end

  def process_array(node)
    elements = node.children.map { |child| process_node_to_string(child) }
    "[]interface{}{#{elements.join(", ")}}"
  end

  def process_hash(node)
    # Ruby hash -> Go map
    pairs = []
    node.children.each_slice(2) do |key, value|
      key_str = process_node_to_string(key)
      value_str = process_node_to_string(value)
      pairs << "#{key_str}: #{value_str}"
    end
    "map[interface{}]interface{}{#{pairs.join(", ")}}"
  end

  # Helper methods

  def extract_arguments(args_node)
    return "" if args_node.nil? || args_node.type != :args
    
    args = []
    args_node.children.each do |arg|
      if arg.type == :arg
        arg_name = arg.children[0].to_s
        go_name = snake_to_camel(arg_name)
        args << "#{go_name} interface{}" # Simplified type inference
      end
    end
    args.join(", ")
  end

  def infer_return_type(body)
    return nil unless body
    
    # Simple heuristics for return type
    if body.type == :int || (body.type == :send && body.children[1] == :to_i)
      "int"
    elsif body.type == :float || (body.type == :send && body.children[1] == :to_f)
      "float64"
    elsif body.type == :str || body.type == :dstr
      "string"
    elsif body.type == :true || body.type == :false
      "bool"
    else
      nil # Will default to interface{}
    end
  end

  def process_node_to_string(node)
    return "nil" if node.nil?
    
    case node.type
    when :int, :float
      node.children[0].to_s
    when :str, :dstr
      process_string(node)
    when :true, :false
      process_boolean(node)
    when :nil
      "nil"
    when :lvar, :ivar, :cvar, :gvar
      process_variable(node)
    when :const
      process_constant(node)
    when :send
      result = process_send(node)
      result.is_a?(String) ? result : "/* send */"
    when :return
      value = node.children[0]
      value ? "return #{process_node_to_string(value)}" : "return"
    when :begin
      # For begin nodes, process children and return last expression
      if node.children.any?
        process_node_to_string(node.children.last)
      else
        "/* empty block */"
      end
    else
      # For complex nodes, try to process them
      old_code = @go_code.dup
      @go_code = []
      process_node(node)
      result = @go_code.join("; ")
      @go_code = old_code
      result.length > 0 ? result : "/* #{node.type} */"
    end
  end

  def add_code(line)
    indent = "    " * @indent_level
    @go_code << "#{indent}#{line}" unless line.nil?
  end

  def snake_to_camel(str)
    parts = str.split('_')
    parts[0] + parts[1..-1].map(&:capitalize).join
  end

  # API/HTTP call detection and translation
  def is_api_call?(receiver, method_name)
    return false if receiver.nil?
    
    # Check for common HTTP/REST client patterns
    http_methods = [:get, :post, :put, :delete, :patch, :head, :options]
    return true if http_methods.include?(method_name)
    
    # Check for RestClient, HTTParty, Net::HTTP patterns
    if receiver.type == :const
      const_name = receiver.children[0].to_s
      http_clients = ['RestClient', 'HTTParty', 'Net', 'HTTP']
      return true if http_clients.any? { |client| const_name.include?(client) }
    end
    
    false
  end

  def process_api_call(node, receiver, method_name, args)
    @imports.add('net/http')
    @imports.add('io')
    @imports.add('bytes')
    @imports.add('encoding/json')
    
    http_method = method_name.to_s.upcase
    
    # Extract URL and options
    url = args[0] ? process_node_to_string(args[0]) : "\"\""
    options = args[1] if args.length > 1
    
    # Generate Go HTTP request code
    result = []
    result << "func make#{http_method.capitalize}Request(url string, body []byte, headers map[string]string) (*http.Response, error) {"
    result << "    req, err := http.NewRequest(\"#{http_method}\", url, bytes.NewBuffer(body))"
    result << "    if err != nil {"
    result << "        return nil, err"
    result << "    }"
    result << "    "
    result << "    for key, value := range headers {"
    result << "        req.Header.Set(key, value)"
    result << "    }"
    result << "    "
    result << "    client := &http.Client{}"
    result << "    return client.Do(req)"
    result << "}"
    
    # Add helper function to functions list
    @functions << {
      name: "make#{http_method.capitalize}Request",
      args: "url string, body []byte, headers map[string]string",
      return_type: "(*http.Response, error)",
      code: result.join("\n")
    }
    
    # Generate the actual call
    headers_code = "map[string]string{}"
    body_code = "nil"
    
    if options && options.type == :hash
      # Extract headers and body from options hash
      headers_pairs = []
      body_value = nil
      
      options.children.each_slice(2) do |key_node, value_node|
        key = process_node_to_string(key_node)
        if key.include?("header") || key.include?("Header")
          headers_pairs << "#{key}: #{process_node_to_string(value_node)}"
        elsif key.include?("body") || key.include?("Body")
          body_value = process_node_to_string(value_node)
        end
      end
      
      headers_code = "map[string]string{#{headers_pairs.join(", ")}}" if headers_pairs.any?
      body_code = body_value if body_value
    end
    
    call_code = "resp, err := make#{http_method.capitalize}Request(#{url}, #{body_code}, #{headers_code})"
    add_code(call_code)
    add_code("if err != nil {")
    @indent_level += 1
    add_code("return nil, err")
    @indent_level -= 1
    add_code("}")
    add_code("defer resp.Body.Close()")
    add_code("")
    add_code("body, err := io.ReadAll(resp.Body)")
    add_code("if err != nil {")
    @indent_level += 1
    add_code("return nil, err")
    @indent_level -= 1
    add_code("}")
    add_code("")
    add_code("return body, nil")
    
    return "/* HTTP #{http_method} request */"
  end

  def process_array_transform(node, receiver, args, transform_type)
    # This method is no longer used - blocks are handled in process_block_transform
    # Keeping for backwards compatibility
    receiver_str = process_node_to_string(receiver)
    "#{transform_type}(#{receiver_str})"
  end

  def process_block_transform(node, send_node, args, body, transform_type)
    array = process_node_to_string(send_node.children[0])
    var_name = if args && args.children && args.children[0] && args.children[0].children
                 args.children[0].children[0].to_s
               else
                 "item"
               end
    go_var = snake_to_camel(var_name)
    
    case transform_type
    when "map"
      # array.map { |x| ... } -> map over array
      add_code("result := make([]interface{}, len(#{array}))")
      add_code("for i, #{go_var} := range #{array} {")
      @indent_level += 1
      # Process body to get transformation
      old_code = @go_code.dup
      @go_code = []
      process_node(body) if body
      transform_expr = @go_code.last || go_var
      @go_code = old_code
      add_code("result[i] = #{transform_expr}")
      @indent_level -= 1
      add_code("}")
      return "result"
    when "filter"
      # array.select { |x| ... } -> filter array
      add_code("var result []interface{}")
      add_code("for _, #{go_var} := range #{array} {")
      @indent_level += 1
      old_code = @go_code.dup
      @go_code = []
      process_node(body) if body
      condition = @go_code.last || "true"
      @go_code = old_code
      add_code("if #{condition} {")
      @indent_level += 1
      add_code("result = append(result, #{go_var})")
      @indent_level -= 1
      add_code("}")
      @indent_level -= 1
      add_code("}")
      return "result"
    when "reject"
      # array.reject { |x| ... } -> filter with negation
      add_code("var result []interface{}")
      add_code("for _, #{go_var} := range #{array} {")
      @indent_level += 1
      old_code = @go_code.dup
      @go_code = []
      process_node(body) if body
      condition = @go_code.last || "false"
      @go_code = old_code
      add_code("if !(#{condition}) {")
      @indent_level += 1
      add_code("result = append(result, #{go_var})")
      @indent_level -= 1
      add_code("}")
      @indent_level -= 1
      add_code("}")
      return "result"
    end
  end

  def generate_final_code
    result = []
    result << "package main"
    result << ""
    
    if @imports.any?
      imports_list = @imports.sort.map { |imp| "\"#{imp}\"" }.join("\n    ")
      result << "import ("
      result << "    #{imports_list}"
      result << ")"
      result << ""
    end

    # Add helper functions for complex operations
    add_helper_functions(result)

    # Add functions
    @functions.each do |func|
      result << func[:code]
      result << ""
    end

    # Add main function if we have top-level code
    if @go_code.any? && !@functions.any? { |f| f[:name] == "main" }
      result << "func main() {"
      result.concat(@go_code)
      result << "}"
    elsif @go_code.any?
      result.concat(@go_code)
    end

    result.join("\n")
  end

  def add_helper_functions(result)
    # Add helper functions for operations that don't have direct Go equivalents
    needs_reverse = @go_code.join.include?("reverseString") || @go_code.join.include?("reverseArray")
    needs_array_ops = @go_code.join.include?("mapArray") || @go_code.join.include?("filterArray") || @go_code.join.include?("rejectArray")
    
    if needs_reverse
      result << "func reverseString(s string) string {"
      result << "    runes := []rune(s)"
      result << "    for i, j := 0, len(runes)-1; i < j; i, j = i+1, j-1 {"
      result << "        runes[i], runes[j] = runes[j], runes[i]"
      result << "    }"
      result << "    return string(runes)"
      result << "}"
      result << ""
      result << "func reverseArray(arr []interface{}) []interface{} {"
      result << "    result := make([]interface{}, len(arr))"
      result << "    for i, j := 0, len(arr)-1; i < len(arr); i, j = i+1, j-1 {"
      result << "        result[i] = arr[j]"
      result << "    }"
      result << "    return result"
      result << "}"
      result << ""
    end
    
    if needs_array_ops
      result << "// Note: mapArray, filterArray, and rejectArray require function arguments"
      result << "// These are placeholders - implement with actual function parameters"
      result << ""
    end
  end
end
