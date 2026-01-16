# Ruby to Swift AST Translator
# This class handles the actual translation of Ruby AST nodes to Swift code

require 'set'

class RubyToSwiftTranslator
  def initialize(ruby_code = nil)
    @swift_code = []
    @indent_level = 0
    @imports = Set.new(['Foundation'])
    @functions = []
    @in_function = false
    @current_function_body = []
    @ruby_code = ruby_code
    @unhandled_nodes = []
  end

  def get_unhandled_nodes
    @unhandled_nodes.to_a
  end

  def get_ruby_code
    @ruby_code
  end

  def translate(ast)
    return "import Foundation\n\n// Empty translation\n" if ast.nil?

    @swift_code = []
    @indent_level = 0
    @imports = Set.new(['Foundation'])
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
    when :irange, :erange
      process_range(node)
    when :op_asgn
      process_op_asgn(node)
    when :case
      process_case(node)
    when :sym
      process_symbol(node)
    when :kwbegin
      process_kwbegin(node)
    when :rescue
      process_rescue(node)
    when :ensure
      process_ensure(node)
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
    
    # Determine return type
    return_type = infer_return_type(body) || "Any"
    return_clause = return_type != "Void" ? " -> #{return_type}" : ""

    # Process function body first
    old_in_function = @in_function
    old_swift_code = @swift_code.dup
    old_indent = @indent_level
    @swift_code = []
    @in_function = true
    @indent_level = 1

    if body
      process_node(body)
      
      # If body is a single expression, convert it to a return statement
      if body.type != :begin && @swift_code.empty?
        # Single expression - convert to return statement
        expr_str = process_node_to_string(body)
        add_code("return #{expr_str}")
      elsif body.type == :begin && @swift_code.empty? && body.children.any?
        # Begin block with expressions but no statements - return the last expression
        last_expr = body.children.last
        if last_expr && last_expr.type != :return
          expr_str = process_node_to_string(last_expr)
          add_code("return #{expr_str}")
        end
      elsif @swift_code.any? && !@swift_code.last.include?("return")
        # Check if the last line is an expression that should be returned
        last_line = @swift_code.last
        unless last_line.match?(/^(if|for|while|func|class|return|var|let|import)/)
          # It's likely an expression - wrap it in return if function has return type
          if return_type != "Void"
            @swift_code[-1] = "    return #{last_line.strip}"
          end
        end
      end
    end

    body_code = @swift_code.join("\n")
    
    func_code = []
    func_code << "func #{method_name}(#{arg_list})#{return_clause} {"
    if body_code.length > 0
      func_code << body_code
    else
      func_code << "    // Empty function"
    end
    func_code << "}"
    
    @functions << {
      name: method_name,
      args: arg_list,
      return_type: return_type,
      code: func_code.join("\n")
    }

    # Restore state
    @swift_code = old_swift_code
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
      args_str = args.map { |arg| process_node_to_string(arg) }.join(", ")
      add_code("print(#{args_str})")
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
      return "#{receiver_str}.count"
    # Random number generation
    when :rand
      if receiver.nil?
        # rand -> Double.random(in: 0...1)
        return "Double.random(in: 0...1)"
      elsif args.empty?
        # n.rand -> Int.random(in: 0..<n)
        n = process_node_to_string(receiver)
        return "Int.random(in: 0..<#{n})"
      else
        # rand(max) -> Int.random(in: 0..<max)
        max = process_node_to_string(args[0])
        return "Int.random(in: 0..<#{max})"
      end
    # Array/String methods
    when :reverse
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.reversed()"
    when :map, :collect
      return process_array_transform(node, receiver, args, "map")
    when :select, :find_all
      return process_array_transform(node, receiver, args, "filter")
    when :reject
      return process_array_transform(node, receiver, args, "reject")
    when :first
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}.first"
      else
        n = process_node_to_string(args[0])
        return "Array(#{receiver_str}.prefix(#{n}))"
      end
    when :last
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}.last"
      else
        n = process_node_to_string(args[0])
        return "Array(#{receiver_str}.suffix(#{n}))"
      end
    when :join
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}.joined()"
      else
        separator = process_node_to_string(args[0])
        return "#{receiver_str}.joined(separator: #{separator})"
      end
    when :include?
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{receiver_str}.contains(#{value})"
    when :empty?
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.isEmpty"
    # String methods
    when :upcase, :downcase, :capitalize
      receiver_str = process_node_to_string(receiver)
      case method_name
      when :upcase
        return "#{receiver_str}.uppercased()"
      when :downcase
        return "#{receiver_str}.lowercased()"
      when :capitalize
        return "#{receiver_str}.capitalized"
      end
    when :split
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}.components(separatedBy: CharacterSet.whitespaces)"
      else
        separator = process_node_to_string(args[0])
        return "#{receiver_str}.components(separatedBy: #{separator})"
      end
    when :strip, :lstrip, :rstrip
      receiver_str = process_node_to_string(receiver)
      case method_name
      when :strip
        return "#{receiver_str}.trimmingCharacters(in: .whitespaces)"
      when :lstrip
        return "#{receiver_str}.trimmingCharacters(in: .whitespacesAndNewlines)"
      when :rstrip
        return "#{receiver_str}.trimmingCharacters(in: .whitespacesAndNewlines)"
      end
    when :gsub, :sub
      receiver_str = process_node_to_string(receiver)
      @imports.add('Foundation')
      pattern = process_node_to_string(args[0])
      replacement = process_node_to_string(args[1])
      if method_name == :gsub
        return "#{receiver_str}.replacingOccurrences(of: #{pattern}, with: #{replacement}, options: .regularExpression)"
      else
        # For single replacement, we'd need more complex logic
        return "#{receiver_str}.replacingOccurrences(of: #{pattern}, with: #{replacement})"
      end
    # Type conversions
    when :to_i, :to_int
      receiver_str = process_node_to_string(receiver)
      return "Int(#{receiver_str}) ?? 0"
    when :to_s, :to_str
      receiver_str = process_node_to_string(receiver)
      return "String(describing: #{receiver_str})"
    when :to_f, :to_float
      receiver_str = process_node_to_string(receiver)
      return "Double(#{receiver_str}) ?? 0.0"
    # Array operations
    when :push, :<<
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{receiver_str}.append(#{value})"
    when :pop
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.removeLast()"
    when :shift
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.removeFirst()"
    when :unshift
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{receiver_str}.insert(#{value}, at: 0)"
    when :sort
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.sorted()"
    when :uniq, :uniq!
      receiver_str = process_node_to_string(receiver)
      return "Array(Set(#{receiver_str}))"
    when :compact
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.compactMap { $0 }"
    # Dictionary methods
    when :keys
      receiver_str = process_node_to_string(receiver)
      return "Array(#{receiver_str}.keys)"
    when :values
      receiver_str = process_node_to_string(receiver)
      return "Array(#{receiver_str}.values)"
    when :has_key?, :key?
      receiver_str = process_node_to_string(receiver)
      key = process_node_to_string(args[0])
      return "#{receiver_str}[#{key}] != nil"
    when :merge, :merge!
      receiver_str = process_node_to_string(receiver)
      other = process_node_to_string(args[0])
      return "#{receiver_str}.merging(#{other}) { (_, new) in new }"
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
      expr_str = process_node_to_string(expression)
      add_code("switch #{expr_str} {")
    else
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
          add_code("case #{cond_str}:")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
        end
      else
        cond_str = process_node_to_string(conditions)
        add_code("case #{cond_str}:")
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
    loop_type = node.type == :while ? "while" : "while !"
    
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
    # Convert Ruby naming to Swift naming (snake_case to camelCase)
    go_name = snake_to_camel(var_name)
    go_name
  end

  def process_number(node)
    node.children[0].to_s
  end

  def process_string(node)
    if node.type == :dstr
      # Interpolated string - convert to Swift string interpolation
      return process_interpolated_string(node)
    else
      # Regular string literal
      escaped = escape_string(node.children[0])
      "\"#{escaped}\""
    end
  end

  def process_interpolated_string(node)
    # Swift uses \(expression) for string interpolation
    format_parts = []
    
    node.children.each do |child|
      if child.type == :str
        # Literal string part
        escaped = escape_string(child.children[0])
        format_parts << escaped
      else
        # Interpolated expression
        expr_str = process_node_to_string(child)
        format_parts << "\\(#{expr_str})"
      end
    end
    
    format_string = format_parts.join('')
    "\"#{format_string}\""
  end

  def process_boolean(node)
    node.type == :true ? "true" : "false"
  end

  def process_nil(node)
    "nil"
  end

  def process_block(node)
    # Ruby blocks - convert to Swift closures or loops
    send_node, args, body = node.children
    
    if send_node&.type == :send
      method_name = send_node.children[1]
      case method_name
      when :times
        # n.times { } -> for i in 0..<n { }
        n = process_node_to_string(send_node.children[0])
        var_name = args&.children&.[](0)&.children&.[](0)&.to_s || "i"
        swift_var = snake_to_camel(var_name)
        add_code("for #{swift_var} in 0..<#{n} {")
        @indent_level += 1
        process_node(body) if body
        @indent_level -= 1
        add_code("}")
        return
      when :each
        # array.each { |x| } -> for x in array { }
        receiver = send_node.children[0]
        
        # Handle range.each specially - check for begin wrapper (parentheses)
        range_node = receiver
        if receiver && receiver.type == :begin && receiver.children.any?
          range_node = receiver.children[0]
        end
        
        if range_node && (range_node.type == :irange || range_node.type == :erange)
          start_val, end_val = range_node.children
          start_str = process_node_to_string(start_val)
          end_str = process_node_to_string(end_val)
          var_name = if args && args.children && args.children[0] && args.children[0].children
                      args.children[0].children[0].to_s
                    else
                      "i"
                    end
          swift_var = snake_to_camel(var_name)
          add_code("for #{swift_var} in #{start_str}...#{end_str} {")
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
          swift_key = snake_to_camel(key_name)
          swift_value = snake_to_camel(value_name)
          add_code("for (#{swift_key}, #{swift_value}) in #{receiver_str} {")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
          add_code("}")
          return
        else
          # Array iteration: array.each { |x| }
          var_name = if args && args.children && args.children[0] && args.children[0].children
                      args.children[0].children[0].to_s
                    else
                      "item"
                    end
          swift_var = snake_to_camel(var_name)
          add_code("for #{swift_var} in #{receiver_str} {")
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
    
    # Generic block - convert to closure
    add_code("{ // closure")
    @indent_level += 1
    process_node(body) if body
    @indent_level -= 1
    add_code("}()")
  end

  def process_class(node)
    # Ruby classes -> Swift classes
    class_name = node.children[0].children[0].to_s
    body = node.children[2]
    
    add_code("class #{class_name} {")
    @indent_level += 1
    if body
      process_node(body)
    else
      add_code("// Empty class")
    end
    @indent_level -= 1
    add_code("}")
  end

  def process_module(node)
    # Ruby modules - convert to Swift extensions or protocols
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
    
    swift_var = snake_to_camel(var_name)
    
    # Handle ternary operator (if node used as value) - Swift supports ternary!
    if value && value.type == :if
      condition, true_branch, false_branch = value.children
      cond_str = process_node_to_string(condition)
      true_str = process_node_to_string(true_branch)
      false_str = process_node_to_string(false_branch)
      
      # Swift ternary: condition ? value_if_true : value_if_false
      ternary_str = "#{cond_str} ? #{true_str} : #{false_str}"
      
      # Determine if it's a declaration or assignment
      if node.type == :lvasgn && !@in_function
        add_code("var #{swift_var} = #{ternary_str}")
      else
        add_code("#{swift_var} = #{ternary_str}")
      end
      return
    end
    
    # Handle array and hash literals specially
    if value && value.type == :array
      value_str = process_array(value)
    elsif value && value.type == :hash
      value_str = process_hash(value)
    else
      value_str = process_node_to_string(value)
    end
    
    # Determine if it's a declaration or assignment
    if node.type == :lvasgn && !@in_function
      add_code("var #{swift_var} = #{value_str}")
    else
      add_code("#{swift_var} = #{value_str}")
    end
  end

  def process_array(node)
    elements = node.children.map { |child| process_node_to_string(child) }
    "[#{elements.join(", ")}]"
  end

  def process_range(node)
    # Ruby range (1..5) -> Swift 1...5 (closed range)
    start_val, end_val = node.children
    start_str = process_node_to_string(start_val)
    end_str = process_node_to_string(end_val)
    "#{start_str}...#{end_str}"
  end

  def process_op_asgn(node)
    # Ruby i += 1 -> Swift i += 1 (same syntax!)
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
    
    unless var_name
      add_code(unhandled_node_comment(:op_asgn))
      return
    end
    
    # Map operator symbol to string
    op_symbol = case op
                when :+ then "+="
                when :- then "-="
                when :* then "*="
                when :/ then "/="
                when :% then "%="
                else op.to_s
                end
    
    value_str = process_node_to_string(value_node)
    swift_var = snake_to_camel(var_name)
    
    add_code("#{swift_var} #{op_symbol} #{value_str}")
  end

  def process_hash(node)
    # Ruby hash -> Swift dictionary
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
    "[#{pairs.join(", ")}]"
  end

  def process_symbol(node)
    # Ruby symbol :name -> Swift string "name"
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
    # Swift: do...catch...defer
    body = node.children[0]
    resbodies = node.children[1..-1].select { |c| c && c.type == :resbody }
    ensure_clause = node.children.find { |c| c && c.type == :ensure } || ensure_node
    
    add_code("do {")
    @indent_level += 1
    
    # Handle ensure (defer in Swift)
    if ensure_clause && ensure_clause.children[0]
      add_code("defer {")
      @indent_level += 1
      process_node(ensure_clause.children[0])
      @indent_level -= 1
      add_code("}")
    end
    
    # Process the main body
    process_node(body) if body
    
    @indent_level -= 1
    
    # Handle rescue clauses (catch in Swift)
    if resbodies.any?
      resbodies.each do |resbody|
        # resbody structure: [exception_classes, exception_var, rescue_body]
        exception_classes = resbody.children[0]
        exception_var = resbody.children[1]
        rescue_body = resbody.children[2]
        
        add_code("} catch {")
        @indent_level += 1
        
        if exception_var && exception_var.type == :lvasgn
          var_name = exception_var.children[0].to_s
          swift_var = snake_to_camel(var_name)
          add_code("let #{swift_var} = error")
        end
        
        process_node(rescue_body) if rescue_body
        @indent_level -= 1
      end
    else
      add_code("} catch {")
      @indent_level += 1
      add_code("print(error)")
      @indent_level -= 1
    end
    
    add_code("}")
  end

  def process_ensure(node)
    # Ensure is handled within process_rescue as defer
    process_node(node.children[0]) if node.children[0]
  end

  # Helper methods

  def extract_arguments(args_node)
    return "" if args_node.nil? || args_node.type != :args
    
    args = []
    args_node.children.each do |arg|
      if arg.type == :arg
        arg_name = arg.children[0].to_s
        swift_name = snake_to_camel(arg_name)
        args << "#{swift_name}: Any"
      elsif arg.type == :optarg
        # Optional argument with default value
        arg_name = arg.children[0].to_s
        swift_name = snake_to_camel(arg_name)
        default_value = arg.children[1]
        default_str = default_value ? process_node_to_string(default_value) : nil
        if default_str
          args << "#{swift_name}: Any = #{default_str}"
        else
          args << "#{swift_name}: Any"
        end
      end
    end
    args.join(", ")
  end

  def infer_return_type(body)
    return nil unless body
    
    # Simple heuristics for return type
    if body.type == :int || (body.type == :send && body.children[1] == :to_i)
      "Int"
    elsif body.type == :float || (body.type == :send && body.children[1] == :to_f)
      "Double"
    elsif body.type == :str || body.type == :dstr
      "String"
    elsif body.type == :true || body.type == :false
      "Bool"
    else
      nil # Will default to Any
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
    when :sym
      process_symbol(node)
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
      old_code = @swift_code.dup
      @swift_code = []
      process_node(node)
      result = @swift_code.join("; ")
      @swift_code = old_code
      result.length > 0 ? result : "/* #{node.type} */"
    end
  end

  def add_code(line)
    indent = "    " * @indent_level
    @swift_code << "#{indent}#{line}" unless line.nil?
  end

  def snake_to_camel(str)
    parts = str.split('_')
    parts[0] + parts[1..-1].map(&:capitalize).join
  end

  def escape_string(str)
    # Escape special characters for Swift string literals
    str.to_s.gsub('\\', '\\\\')
       .gsub('"', '\\"')
       .gsub("\n", "\\n")
       .gsub("\t", "\\t")
       .gsub("\r", "\\r")
  end

  # API/HTTP call detection and translation
  def is_api_call?(receiver, method_name)
    return false if receiver.nil?
    
    http_methods = [:get, :post, :put, :delete, :patch, :head, :options]
    return true if http_methods.include?(method_name)
    
    if receiver.type == :const
      const_name = receiver.children[0].to_s
      http_clients = ['RestClient', 'HTTParty', 'Net', 'HTTP']
      return true if http_clients.any? { |client| const_name.include?(client) }
    end
    
    false
  end

  def process_api_call(node, receiver, method_name, args)
    @imports.add('Foundation')
    
    http_method = method_name.to_s.capitalize
    
    # Extract URL and options
    url = args[0] ? process_node_to_string(args[0]) : '""'
    options = args[1] if args.length > 1
    
    # Generate Swift URLSession code
    add_code("// HTTP #{http_method} request")
    add_code("let url = URL(string: #{url})!")
    add_code("var request = URLRequest(url: url)")
    add_code("request.httpMethod = \"#{http_method}\"")
    
    headers_code = "[:]"
    body_code = "nil"
    
    if options && options.type == :hash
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
      
      if headers_pairs.any?
        add_code("request.allHTTPHeaderFields = [")
        @indent_level += 1
        headers_pairs.each do |pair|
          add_code(pair + ",")
        end
        @indent_level -= 1
        add_code("]")
      end
      
      if body_value
        add_code("request.httpBody = try? JSONSerialization.data(withJSONObject: #{body_value})")
      end
    end
    
    add_code("")
    add_code("let task = URLSession.shared.dataTask(with: request) { data, response, error in")
    @indent_level += 1
    add_code("if let error = error {")
    @indent_level += 1
    add_code("print(\"Error: \\(error)\")")
    @indent_level -= 1
    add_code("} else if let data = data {")
    @indent_level += 1
    add_code("let result = try? JSONSerialization.jsonObject(with: data)")
    @indent_level -= 1
    add_code("}")
    @indent_level -= 1
    add_code("}")
    add_code("task.resume()")
    
    return "/* HTTP #{http_method} request */"
  end

  def process_array_transform(node, receiver, args, transform_type)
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
    swift_var = snake_to_camel(var_name)
    
    case transform_type
    when "map"
      # array.map { |x| ... } -> array.map { x in ... }
      old_code = @swift_code.dup
      @swift_code = []
      process_node(body) if body
      transform_expr = @swift_code.last || swift_var
      @swift_code = old_code
      return "#{array}.map { #{swift_var} in #{transform_expr} }"
    when "filter"
      # array.select { |x| ... } -> array.filter { x in ... }
      old_code = @swift_code.dup
      @swift_code = []
      process_node(body) if body
      condition = @swift_code.last || "true"
      @swift_code = old_code
      return "#{array}.filter { #{swift_var} in #{condition} }"
    when "reject"
      # array.reject { |x| ... } -> array.filter { !(...) }
      old_code = @swift_code.dup
      @swift_code = []
      process_node(body) if body
      condition = @swift_code.last || "false"
      @swift_code = old_code
      return "#{array}.filter { !(#{condition}) }"
    end
  end

  def generate_final_code
    result = []
    
    if @imports.any?
      imports_list = @imports.sort.map { |imp| "import #{imp}" }.join("\n")
      result << imports_list
      result << ""
    end

    # Add functions
    @functions.each do |func|
      result << func[:code]
      result << ""
    end

    # Add main code
    if @swift_code.any?
      result.concat(@swift_code)
    end

    result.join("\n")
  end
end
