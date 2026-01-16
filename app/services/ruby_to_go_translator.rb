# Ruby to Go AST Translator
# This class handles the actual translation of Ruby AST nodes to Go code

class RubyToGoTranslator < BaseTranslator
  protected

  def initialize_language_specific
    # Go-specific initialization
  end

  def default_imports
    ['fmt']
  end

  def default_empty_code
    "package main\n\nimport \"fmt\"\n\nfunc main() {\n}\n"
  end

  def unhandled_node_comment(node_type)
    "// TODO: Unhandled node type: #{node_type}"
  end

  def empty_block_comment
    "/* empty block */"
  end

  def convert_variable_name(var_name)
    snake_to_camel(var_name)
  end

  private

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
    old_code = @code.dup
    old_indent = @indent_level
    @code = []
    @in_function = true
    @indent_level = 1

    if body
      process_node(body)
      
      # If body is a single expression (not a begin block with multiple statements),
      # and there's no explicit return, we need to add a return statement
      if body.type != :begin && @code.empty?
        # Single expression - convert to return statement
        expr_str = process_node_to_string(body)
        add_code("return #{expr_str}")
      elsif body.type == :begin && @code.empty? && body.children.any?
        # Begin block with expressions but no statements - return the last expression
        last_expr = body.children.last
        if last_expr && last_expr.type != :return
          expr_str = process_node_to_string(last_expr)
          add_code("return #{expr_str}")
        end
      elsif @code.any? && !@code.last.include?("return")
        # Check if the last line is an expression that should be returned
        # (This handles cases where expressions are processed but not returned)
        last_line = @code.last
        # If it's not a statement (no semicolon, not a control structure), it might need a return
        unless last_line.match?(/^(if|for|while|switch|return|var|const|func|type|package|import)/)
          # It's likely an expression - wrap it in return if function has return type
          if return_type != "void" && return_type != "Void"
            @code[-1] = "return #{last_line.strip}"
          end
        end
      end
    end

    body_code = @code.join("\n")
    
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
    @code = old_code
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

  def process_case(node)
    # Case node structure: [expression, when1, when2, ..., else_clause]
    # Expression can be nil for case without expression
    expression = node.children[0]
    remaining = node.children[1..-1] || []
    
    # Separate when clauses from else clause
    when_clauses = []
    else_clause = nil
    
    remaining.each do |child|
      if child && child.type == :when
        when_clauses << child
      elsif child
        # This is likely the else clause
        else_clause = child
      end
    end
    
    if expression
      # Case with expression: switch expression { case value1: ... case value2: ... default: ... }
      expr_str = process_node_to_string(expression)
      add_code("switch #{expr_str} {")
    else
      # Case without expression: if-else chain
      add_code("switch {")
    end
    
    @indent_level += 1
    
    when_clauses.each do |when_node|
      next unless when_node.type == :when
      
      conditions, body = when_node.children
      
      # Handle multiple conditions in when clause
      if conditions && conditions.type == :array
        conditions.children.each do |cond|
          cond_str = process_node_to_string(cond)
          if expression
            add_code("case #{cond_str}:")
          else
            add_code("case #{cond_str}:")
          end
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
        end
      else
        cond_str = process_node_to_string(conditions)
        if expression
          add_code("case #{cond_str}:")
        else
          add_code("case #{cond_str}:")
        end
        @indent_level += 1
        process_node(body) if body
        @indent_level -= 1
      end
    end
    
    if else_clause
      add_code("default:")
      @indent_level += 1
      process_node(else_clause)
      @indent_level -= 1
    end
    
    @indent_level -= 1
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

  # process_variable, process_number, process_boolean, process_nil, process_constant
  # are now inherited from BaseTranslator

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

  # Inherited from BaseTranslator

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
        receiver = send_node.children[0]
        
        # Handle range.each specially - must check BEFORE converting to string
        # Check if receiver is a range, or if it's wrapped in a begin node (parentheses)
        range_node = receiver
        if receiver && receiver.type == :begin && receiver.children.any?
          range_node = receiver.children[0]
        end
        
        if range_node && (range_node.type == :irange || range_node.type == :erange)
          start_val, end_val = range_node.children
          start_str = process_node_to_string(start_val)
          end_str = process_node_to_string(end_val)
          var_name = if args&.children&.[](0)&.children
                      args.children[0].children[0].to_s
                    else
                      "i"
                    end
          go_var = snake_to_camel(var_name)
          add_code("for #{go_var} := #{start_str}; #{go_var} <= #{end_str}; #{go_var}++ {")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
          add_code("}")
          return
        end
        
        # Check if it's a hash.each (two block arguments) or array.each (one argument)
        block_args_count = args&.children&.length || 0
        receiver_str = process_node_to_string(receiver)
        
        if block_args_count == 2
          # Hash iteration: hash.each { |k, v| }
          key_name = if args.children[0] && args.children[0].children
                      args.children[0].children[0].to_s
                    else
                      "key"
                    end
          value_name = if args.children[1] && args.children[1].children
                        args.children[1].children[0].to_s
                      else
                        "value"
                      end
          go_key = snake_to_camel(key_name)
          go_value = snake_to_camel(value_name)
          add_code("for #{go_key}, #{go_value} := range #{receiver_str} {")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
          add_code("}")
          return
        else
          # Array iteration: array.each { |x| }
          var_name = if args&.children&.[](0)&.children
                      args.children[0].children[0].to_s
                    else
                      "item"
                    end
          go_var = snake_to_camel(var_name)
          add_code("for _, #{go_var} := range #{receiver_str} {")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
          add_code("}")
          return
        end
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

  # Inherited from BaseTranslator

  def process_assignment(node)
    var_name = node.children[0].to_s
    value = node.children[1]
    
    go_var = snake_to_camel(var_name)
    
    # Handle ternary operator (if node used as value) - Go doesn't support ternary
    if value && value.type == :if
      condition, true_branch, false_branch = value.children
      cond_str = process_node_to_string(condition)
      true_str = process_node_to_string(true_branch)
      false_str = process_node_to_string(false_branch)
      
      # Determine if it's a declaration or assignment
      if node.type == :lvasgn && !@in_function
        # For declaration, we need to declare the variable first, then assign in if-else
        # We'll use a temporary approach: declare with zero value, then assign
        add_code("var #{go_var} string")
        add_code("if #{cond_str} {")
        @indent_level += 1
        add_code("#{go_var} = #{true_str}")
        @indent_level -= 1
        if false_branch
          add_code("} else {")
          @indent_level += 1
          add_code("#{go_var} = #{false_str}")
          @indent_level -= 1
        end
        add_code("}")
      else
        # For assignment, just use if-else
        add_code("if #{cond_str} {")
        @indent_level += 1
        add_code("#{go_var} = #{true_str}")
        @indent_level -= 1
        if false_branch
          add_code("} else {")
          @indent_level += 1
          add_code("#{go_var} = #{false_str}")
          @indent_level -= 1
        end
        add_code("}")
      end
      return
    end
    
    # Handle array and hash literals specially - they return strings
    if value && value.type == :array
      value_str = process_array(value)
    elsif value && value.type == :hash
      value_str = process_hash(value)
    else
      value_str = process_node_to_string(value)
    end
    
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

  def process_range(node)
    # Ruby range (1..5) -> Go representation
    # This is mainly used in process_node_to_string, actual loops handle it in process_block
    start_val, end_val = node.children
    start_str = process_node_to_string(start_val)
    end_str = process_node_to_string(end_val)
    
    # Return a representation that can be used in expressions
    # For actual loops, this is handled in process_block when .each is called
    "range(#{start_str}, #{end_str})"
  end

  def process_op_asgn(node)
    # Ruby i += 1 -> Go i = i + 1
    # op_asgn structure: [:lvasgn, :i], :+, [int, 1]
    var_node, op, value_node = node.children
    
    # Extract variable name from lvasgn or ivasgn node
    var_name = if var_node && (var_node.type == :lvasgn || var_node.type == :ivasgn)
                 var_node.children[0].to_s
               elsif var_node && (var_node.type == :lvar || var_node.type == :ivar)
                 var_node.children[0].to_s
               else
                 nil
               end
    
    return unless var_name
    
    op_symbol = op.to_s
    
    # Map Ruby operators to Go operators
    go_op = case op_symbol
            when "+=", "+" then "+"
            when "-=", "-" then "-"
            when "*=", "*" then "*"
            when "/=", "/" then "/"
            when "%=", "%" then "%"
            else op_symbol
            end
    
    value_str = process_node_to_string(value_node)
    go_var = snake_to_camel(var_name)
    
    add_code("#{go_var} = #{go_var} #{go_op} #{value_str}")
  end

  def process_hash(node)
    # Ruby hash -> Go map
    # Hash structure: [:hash, [:pair, key1, value1], [:pair, key2, value2], ...]
    pairs = []
    node.children.each do |child|
      if child && child.type == :pair
        key, value = child.children
        key_str = process_node_to_string(key)
        value_str = process_node_to_string(value)
        pairs << "#{key_str}: #{value_str}"
      end
    end
    "map[interface{}]interface{}{#{pairs.join(", ")}}"
  end

  def process_symbol(node)
    # Ruby symbol :name -> Go string "name"
    symbol_name = node.children[0].to_s
    "\"#{symbol_name}\""
  end

  def process_kwbegin(node)
    # Ruby begin...rescue...ensure...end
    # kwbegin structure: [:kwbegin, [:rescue, body, resbody1, resbody2, ...], [:ensure, body]]
    rescue_node = node.children.find { |c| c && c.type == :rescue }
    ensure_node = node.children.find { |c| c && c.type == :ensure }
    
    if rescue_node
      # Pass ensure_node to process_rescue if it's a sibling
      process_rescue(rescue_node, ensure_node)
    elsif ensure_node
      # Just ensure without rescue
      process_node(ensure_node.children[0]) if ensure_node.children[0]
    else
      # Just a begin block without rescue or ensure
      node.children.each { |child| process_node(child) }
    end
  end

  def process_rescue(node, ensure_node = nil)
    # Ruby rescue structure: [:rescue, body, resbody1, resbody2, ..., ensure]
    # Go uses defer and recover() for error handling
    body = node.children[0]
    resbodies = node.children[1..-1].select { |c| c && c.type == :resbody }
    ensure_clause = node.children.find { |c| c && c.type == :ensure } || ensure_node
    
    # Go error handling with defer and recover
    add_code("func() {")
    @indent_level += 1
    
    # Handle ensure (defer in Go)
    if ensure_clause && ensure_clause.children[0]
      add_code("defer func() {")
      @indent_level += 1
      process_node(ensure_clause.children[0])
      @indent_level -= 1
      add_code("}()")
    end
    
    # Handle rescue clauses (defer with recover)
    if resbodies.any?
      add_code("defer func() {")
      @indent_level += 1
      add_code("if r := recover(); r != nil {")
      @indent_level += 1
      
      resbodies.each do |resbody|
        # resbody structure: [exception_classes, exception_var, rescue_body]
        exception_classes = resbody.children[0]
        exception_var = resbody.children[1]
        rescue_body = resbody.children[2]
        
        if exception_var && exception_var.type == :lvasgn
          var_name = exception_var.children[0].to_s
          go_var = snake_to_camel(var_name)
          add_code("if #{go_var}, ok := r.(error); ok {")
          @indent_level += 1
          process_node(rescue_body) if rescue_body
          @indent_level -= 1
          add_code("}")
        else
          process_node(rescue_body) if rescue_body
        end
      end
      
      @indent_level -= 1
      add_code("}")
      @indent_level -= 1
      add_code("}()")
    end
    
    # Process the main body
    process_node(body) if body
    
    @indent_level -= 1
    add_code("}()")
  end

  def process_ensure(node)
    # Ensure is handled within process_rescue
    process_node(node.children[0]) if node.children[0]
  end

  # Helper methods

  # extract_arguments is inherited from BaseTranslator
  def format_argument(arg_name)
    go_name = snake_to_camel(arg_name)
    "#{go_name} interface{}"
  end

  def format_optional_argument(arg_name, default_value)
    # Go doesn't support default parameters directly, so we'll just format it as a regular argument
    # The default value handling would need to be done in the function body
    go_name = snake_to_camel(arg_name)
    "#{go_name} interface{}"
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

  # process_node_to_string is inherited from BaseTranslator, but we override nil_value
  def nil_value
    "nil"
  end

  # add_code and snake_to_camel are inherited from BaseTranslator
  # is_api_call? is inherited from ApiCallTranslation concern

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
      old_code = @code.dup
      @code = []
      process_node(body) if body
      transform_expr = @code.last || go_var
      @code = old_code
      add_code("result[i] = #{transform_expr}")
      @indent_level -= 1
      add_code("}")
      return "result"
    when "filter"
      # array.select { |x| ... } -> filter array
      add_code("var result []interface{}")
      add_code("for _, #{go_var} := range #{array} {")
      @indent_level += 1
      old_code = @code.dup
      @code = []
      process_node(body) if body
      condition = @code.last || "true"
      @code = old_code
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
      old_code = @code.dup
      @code = []
      process_node(body) if body
      condition = @code.last || "false"
      @code = old_code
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
    if @code.any? && !@functions.any? { |f| f[:name] == "main" }
      result << "func main() {"
      result.concat(@code)
      result << "}"
    elsif @code.any?
      result.concat(@code)
    end

    result.join("\n")
  end

  def add_helper_functions(result)
    # Add helper functions for operations that don't have direct Go equivalents
    needs_reverse = @code.join.include?("reverseString") || @code.join.include?("reverseArray")
    needs_array_ops = @code.join.include?("mapArray") || @code.join.include?("filterArray") || @code.join.include?("rejectArray")
    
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
