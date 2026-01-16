# Ruby to Python AST Translator
# This class handles the actual translation of Ruby AST nodes to Python code

require 'set'

class RubyToPythonTranslator
  def initialize(ruby_code = nil)
    @python_code = []
    @indent_level = 0
    @imports = Set.new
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
    return "#!/usr/bin/env python3\n\n# Empty translation\n" if ast.nil?

    @python_code = []
    @indent_level = 0
    @imports = Set.new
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
      add_code("# TODO: Unhandled node type: #{node.type}")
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
    
    # Process function body first
    old_in_function = @in_function
    old_python_code = @python_code.dup
    old_indent = @indent_level
    @python_code = []
    @in_function = true
    @indent_level = 1

    if body
      process_node(body)
      
      # If body is a single expression, convert it to a return statement
      if body.type != :begin && @python_code.empty?
        # Single expression - convert to return statement
        expr_str = process_node_to_string(body)
        add_code("return #{expr_str}")
      elsif body.type == :begin && @python_code.empty? && body.children.any?
        # Begin block with expressions but no statements - return the last expression
        last_expr = body.children.last
        if last_expr && last_expr.type != :return
          expr_str = process_node_to_string(last_expr)
          add_code("return #{expr_str}")
        end
      elsif @python_code.any? && !@python_code.last.include?("return")
        # Check if the last line is an expression that should be returned
        last_line = @python_code.last
        unless last_line.match?(/^(if|for|while|def|class|return|import|from)/)
          # It's likely an expression - wrap it in return
          @python_code[-1] = "    return #{last_line.strip}"
        end
      end
    end

    body_code = @python_code.join("\n")
    
    func_code = []
    func_code << "def #{method_name}(#{arg_list}):"
    
    if body_code.length > 0
      func_code << body_code
    else
      func_code << "    pass"
    end
    
    @functions << {
      name: method_name,
      args: arg_list,
      code: func_code.join("\n")
    }

    # Restore state
    @python_code = old_python_code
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
      @imports.add('builtins') # print is built-in, but we'll note it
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
      return "len(#{receiver_str})"
    # Random number generation
    when :rand
      @imports.add('random')
      if receiver.nil?
        # rand -> random.random()
        return "random.random()"
      elsif args.empty?
        # n.rand -> random.randint(0, n-1)
        n = process_node_to_string(receiver)
        return "random.randint(0, #{n} - 1)"
      else
        # rand(max) -> random.randint(0, max-1)
        max = process_node_to_string(args[0])
        return "random.randint(0, #{max} - 1)"
      end
    # Array/String methods
    when :reverse
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}[::-1]"
    when :map, :collect
      return process_array_transform(node, receiver, args, "map")
    when :select, :find_all
      return process_array_transform(node, receiver, args, "filter")
    when :reject
      return process_array_transform(node, receiver, args, "reject")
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
        return "#{receiver_str}[-1]"
      else
        n = process_node_to_string(args[0])
        return "#{receiver_str}[-#{n}:]"
      end
    when :join
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "''.join(#{receiver_str})"
      else
        separator = process_node_to_string(args[0])
        return "#{separator}.join(#{receiver_str})"
      end
    when :include?
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{value} in #{receiver_str}"
    when :empty?
      receiver_str = process_node_to_string(receiver)
      return "len(#{receiver_str}) == 0"
    # String methods
    when :upcase, :downcase, :capitalize
      receiver_str = process_node_to_string(receiver)
      case method_name
      when :upcase
        return "#{receiver_str}.upper()"
      when :downcase
        return "#{receiver_str}.lower()"
      when :capitalize
        return "#{receiver_str}.capitalize()"
      end
    when :split
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}.split()"
      else
        separator = process_node_to_string(args[0])
        return "#{receiver_str}.split(#{separator})"
      end
    when :strip, :lstrip, :rstrip
      receiver_str = process_node_to_string(receiver)
      case method_name
      when :strip
        return "#{receiver_str}.strip()"
      when :lstrip
        return "#{receiver_str}.lstrip()"
      when :rstrip
        return "#{receiver_str}.rstrip()"
      end
    when :gsub, :sub
      receiver_str = process_node_to_string(receiver)
      @imports.add('re')
      pattern = process_node_to_string(args[0])
      replacement = process_node_to_string(args[1])
      if method_name == :gsub
        return "re.sub(#{pattern}, #{replacement}, #{receiver_str})"
      else
        return "re.sub(#{pattern}, #{replacement}, #{receiver_str}, count=1)"
      end
    # Type conversions
    when :to_i, :to_int
      receiver_str = process_node_to_string(receiver)
      return "int(#{receiver_str})"
    when :to_s, :to_str
      receiver_str = process_node_to_string(receiver)
      return "str(#{receiver_str})"
    when :to_f, :to_float
      receiver_str = process_node_to_string(receiver)
      return "float(#{receiver_str})"
    # Array operations
    when :push, :<<
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{receiver_str}.append(#{value})"
    when :pop
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.pop()"
    when :shift
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.pop(0)"
    when :unshift
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{receiver_str}.insert(0, #{value})"
    when :sort
      receiver_str = process_node_to_string(receiver)
      return "sorted(#{receiver_str})"
    when :uniq, :uniq!
      receiver_str = process_node_to_string(receiver)
      return "list(set(#{receiver_str}))"
    when :compact
      receiver_str = process_node_to_string(receiver)
      return "[x for x in #{receiver_str} if x is not None]"
    # Hash/Map methods
    when :keys
      receiver_str = process_node_to_string(receiver)
      return "list(#{receiver_str}.keys())"
    when :values
      receiver_str = process_node_to_string(receiver)
      return "list(#{receiver_str}.values())"
    when :has_key?, :key?
      receiver_str = process_node_to_string(receiver)
      key = process_node_to_string(args[0])
      return "#{key} in #{receiver_str}"
    when :merge, :merge!
      receiver_str = process_node_to_string(receiver)
      other = process_node_to_string(args[0])
      return "{**#{receiver_str}, **#{other}}"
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
    
    add_code("if #{cond_str}:")
    @indent_level += 1
    process_node(true_branch) if true_branch
    @indent_level -= 1
    
    if false_branch
      add_code("else:")
      @indent_level += 1
      process_node(false_branch)
      @indent_level -= 1
    end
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
      first_when = when_clauses.first
      if first_when && first_when.type == :when
        conditions, = first_when.children
        cond_str = process_node_to_string(conditions)
        add_code("if #{expr_str} == #{cond_str}:")
      else
        add_code("if #{expr_str}:")
      end
    else
      first_when = when_clauses.first
      if first_when && first_when.type == :when
        conditions, = first_when.children
        cond_str = process_node_to_string(conditions)
        add_code("if #{cond_str}:")
      else
        add_code("if True:")
      end
    end
    
    @indent_level += 1
    if first_when && first_when.type == :when
      _, body = first_when.children
      process_node(body) if body
    end
    @indent_level -= 1
    
    # Process remaining when clauses as elif
    when_clauses[1..-1].each do |when_node|
      next unless when_node.type == :when
      
      conditions, body = when_node.children
      
      if expression
        if conditions && conditions.type == :array
          conditions.children.each do |cond|
            cond_str = process_node_to_string(cond)
            add_code("elif #{expr_str} == #{cond_str}:")
            @indent_level += 1
            process_node(body) if body
            @indent_level -= 1
          end
        else
          cond_str = process_node_to_string(conditions)
          add_code("elif #{expr_str} == #{cond_str}:")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
        end
      else
        if conditions && conditions.type == :array
          conditions.children.each do |cond|
            cond_str = process_node_to_string(cond)
            add_code("elif #{cond_str}:")
            @indent_level += 1
            process_node(body) if body
            @indent_level -= 1
          end
        else
          cond_str = process_node_to_string(conditions)
          add_code("elif #{cond_str}:")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
        end
      end
    end
    
    if else_clause
      add_code("else:")
      @indent_level += 1
      process_node(else_clause)
      @indent_level -= 1
    end
  end

  def process_loop(node)
    condition, body = node.children
    loop_type = node.type == :while ? "while" : "while not"
    
    cond_str = process_node_to_string(condition)
    
    add_code("#{loop_type} #{cond_str}:")
    @indent_level += 1
    process_node(body) if body
    @indent_level -= 1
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
    # Keep snake_case for Python
    var_name
  end

  def process_number(node)
    node.children[0].to_s
  end

  def process_string(node)
    if node.type == :dstr
      # Interpolated string - convert to f-string or .format()
      return process_interpolated_string(node)
    else
      # Regular string literal
      escaped = escape_string(node.children[0])
      "\"#{escaped}\""
    end
  end

  def process_interpolated_string(node)
    # Python f-strings for interpolation
    format_parts = []
    format_args = []
    
    node.children.each do |child|
      if child.type == :str
        # Literal string part
        escaped = escape_string(child.children[0])
        format_parts << escaped
      else
        # Interpolated expression
        expr_str = process_node_to_string(child)
        format_parts << "{#{expr_str}}"
      end
    end
    
    format_string = format_parts.join('')
    "f\"#{format_string}\""
  end

  def process_boolean(node)
    node.type == :true ? "True" : "False"
  end

  def process_nil(node)
    "None"
  end

  def process_block(node)
    # Ruby blocks - convert to Python comprehensions or loops
    send_node, args, body = node.children
    
    if send_node&.type == :send
      method_name = send_node.children[1]
      case method_name
      when :times
        # n.times { } -> for i in range(n):
        n = process_node_to_string(send_node.children[0])
        var_name = args&.children&.[](0)&.children&.[](0)&.to_s || "i"
        add_code("for #{var_name} in range(#{n}):")
        @indent_level += 1
        process_node(body) if body
        @indent_level -= 1
        return
      when :each
        # array.each { |x| } -> for x in array:
        # hash.each { |k, v| } -> for k, v in hash.items():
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
          # Python ranges are exclusive at the end, so add 1
          add_code("for #{var_name} in range(#{start_str}, #{end_str} + 1):")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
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
          add_code("for #{key_name}, #{value_name} in #{receiver_str}.items():")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
          return
        else
          # Array iteration: array.each { |x| }
          var_name = if args && args.children && args.children[0] && args.children[0].children
                      args.children[0].children[0].to_s
                    else
                      "item"
                    end
          add_code("for #{var_name} in #{receiver_str}:")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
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
    
    # Generic block - convert to lambda or function
    add_code("lambda: ...")
  end

  def process_class(node)
    # Ruby classes -> Python classes
    class_name = node.children[0].children[0].to_s
    body = node.children[2]
    
    add_code("class #{class_name}:")
    @indent_level += 1
    if body
      process_node(body)
    else
      add_code("pass")
    end
    @indent_level -= 1
  end

  def process_module(node)
    # Ruby modules - convert to Python modules/packages
    module_name = node.children[0].children[0].to_s
    add_code("# Module: #{module_name}")
    process_node(node.children[1]) if node.children[1]
  end

  def process_constant(node)
    node.children[0].to_s
  end

  def process_assignment(node)
    var_name = node.children[0].to_s
    value = node.children[1]
    
    # Handle ternary operator (if node used as value) - Python ternary syntax
    if value && value.type == :if
      condition, true_branch, false_branch = value.children
      cond_str = process_node_to_string(condition)
      true_str = process_node_to_string(true_branch)
      false_str = process_node_to_string(false_branch)
      
      # Python ternary: value_if_true if condition else value_if_false
      add_code("#{var_name} = #{true_str} if #{cond_str} else #{false_str}")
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
    
    add_code("#{var_name} = #{value_str}")
  end

  def process_array(node)
    elements = node.children.map { |child| process_node_to_string(child) }
    "[#{elements.join(", ")}]"
  end

  def process_range(node)
    # Ruby range (1..5) -> Python range(1, 6) - Python ranges are exclusive
    start_val, end_val = node.children
    start_str = process_node_to_string(start_val)
    end_str = process_node_to_string(end_val)
    "range(#{start_str}, #{end_str} + 1)"
  end

  def process_op_asgn(node)
    # Ruby i += 1 -> Python i += 1 (same syntax!)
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
    
    add_code("#{var_name} #{op_symbol} #{value_str}")
  end

  def process_hash(node)
    # Ruby hash -> Python dict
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
    "{#{pairs.join(", ")}}"
  end

  def process_symbol(node)
    # Ruby symbol :name -> Python string "name"
    symbol_name = node.children[0].to_s
    "\"#{symbol_name}\""
  end

  def process_kwbegin(node)
    # Ruby begin...rescue...ensure...end
    # kwbegin structure: [:kwbegin, [:rescue, body, resbody1, resbody2, ..., ensure]]
    rescue_node = node.children.find { |c| c && c.type == :rescue }
    if rescue_node
      process_rescue(rescue_node)
    else
      # Just a begin block without rescue
      node.children.each { |child| process_node(child) }
    end
  end

  def process_rescue(node, ensure_node = nil)
    # Ruby rescue structure: [:rescue, body, resbody1, resbody2, ..., ensure]
    # Python: try...except...finally
    body = node.children[0]
    resbodies = node.children[1..-1].select { |c| c && c.type == :resbody }
    ensure_clause = node.children.find { |c| c && c.type == :ensure } || ensure_node
    
    add_code("try:")
    @indent_level += 1
    process_node(body) if body
    @indent_level -= 1
    
    # Handle rescue clauses (except in Python)
    resbodies.each do |resbody|
      # resbody structure: [exception_classes, exception_var, rescue_body]
      exception_classes = resbody.children[0]
      exception_var = resbody.children[1]
      rescue_body = resbody.children[2]
      
      exception_name = nil
      if exception_classes
        # exception_classes can be an array of constants or a single constant
        if exception_classes.type == :array && exception_classes.children.any?
          first_exception = exception_classes.children[0]
          if first_exception && first_exception.type == :const
            # const structure: [:const, namespace, :Name] or [:const, nil, :Name]
            exception_name = first_exception.children[1] ? first_exception.children[1].to_s : first_exception.children[0].to_s
          end
        elsif exception_classes.type == :const
          # const structure: [:const, namespace, :Name] or [:const, nil, :Name]
          exception_name = exception_classes.children[1] ? exception_classes.children[1].to_s : exception_classes.children[0].to_s
        end
      end
      
      # Map Ruby exceptions to Python exceptions
      python_exception = case exception_name
                        when "ZeroDivisionError" then "ZeroDivisionError"
                        when "ArgumentError" then "ValueError"
                        when "StandardError" then "Exception"
                        else "Exception"
                        end
      
      if exception_name
        if exception_var && exception_var.type == :lvasgn
          var_name = exception_var.children[0].to_s
          add_code("except #{python_exception} as #{var_name}:")
        else
          add_code("except #{python_exception}:")
        end
      elsif exception_var && exception_var.type == :lvasgn
        var_name = exception_var.children[0].to_s
        add_code("except Exception as #{var_name}:")
      else
        add_code("except Exception:")
      end
      
      @indent_level += 1
      process_node(rescue_body) if rescue_body
      @indent_level -= 1
    end
    
    # Handle ensure (finally in Python)
    if ensure_clause && ensure_clause.children[0]
      add_code("finally:")
      @indent_level += 1
      process_node(ensure_clause.children[0])
      @indent_level -= 1
    end
  end

  def process_ensure(node)
    # Ensure is handled within process_rescue
    process_node(node.children[0]) if node.children[0]
  end

  # Helper methods

  def extract_arguments(args_node)
    return "" if args_node.nil? || args_node.type != :args
    
    args = []
    args_node.children.each do |arg|
      if arg.type == :arg
        arg_name = arg.children[0].to_s
        args << arg_name
      elsif arg.type == :optarg
        # Optional argument with default value
        arg_name = arg.children[0].to_s
        default_value = arg.children[1]
        default_str = default_value ? process_node_to_string(default_value) : nil
        if default_str
          args << "#{arg_name} = #{default_str}"
        else
          args << arg_name
        end
      end
    end
    args.join(", ")
  end

  def process_node_to_string(node)
    return "None" if node.nil?
    
    case node.type
    when :int, :float
      node.children[0].to_s
    when :str, :dstr
      process_string(node)
    when :true, :false
      process_boolean(node)
    when :nil
      "None"
    when :lvar, :ivar, :cvar, :gvar
      process_variable(node)
    when :const
      process_constant(node)
    when :sym
      process_symbol(node)
    when :send
      result = process_send(node)
      result.is_a?(String) ? result : "# send"
    when :return
      value = node.children[0]
      value ? "return #{process_node_to_string(value)}" : "return"
    when :begin
      # For begin nodes, process children and return last expression
      if node.children.any?
        process_node_to_string(node.children.last)
      else
        "# empty block"
      end
    else
      # For complex nodes, try to process them
      old_code = @python_code.dup
      @python_code = []
      process_node(node)
      result = @python_code.join("; ")
      @python_code = old_code
      result.length > 0 ? result : "# #{node.type}"
    end
  end

  def add_code(line)
    indent = "    " * @indent_level
    @python_code << "#{indent}#{line}" unless line.nil?
  end

  def escape_string(str)
    # Escape special characters for Python string literals
    str.to_s.gsub('\\', '\\\\')
       .gsub('"', '\\"')
       .gsub("\n", '\\n')
       .gsub("\t", '\\t')
       .gsub("\r", '\\r')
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
    @imports.add('requests')
    
    http_method = method_name.to_s.downcase
    
    # Extract URL and options
    url = args[0] ? process_node_to_string(args[0]) : '""'
    options = args[1] if args.length > 1
    
    # Generate Python requests code
    headers_code = "{}"
    body_code = "None"
    params_code = "None"
    
    if options && options.type == :hash
      headers_pairs = []
      body_value = nil
      params_value = nil
      
      options.children.each_slice(2) do |key_node, value_node|
        key = process_node_to_string(key_node)
        if key.include?("header") || key.include?("Header")
          headers_pairs << "#{key}: #{process_node_to_string(value_node)}"
        elsif key.include?("body") || key.include?("Body")
          body_value = process_node_to_string(value_node)
        elsif key.include?("params") || key.include?("Params")
          params_value = process_node_to_string(value_node)
        end
      end
      
      headers_code = "{#{headers_pairs.join(", ")}}" if headers_pairs.any?
      body_code = body_value if body_value
      params_code = params_value if params_value
    end
    
    call_code = "response = requests.#{http_method}(#{url}"
    call_code += ", headers=#{headers_code}" unless headers_code == "{}"
    call_code += ", json=#{body_code}" if body_code != "None"
    call_code += ", params=#{params_code}" if params_code != "None"
    call_code += ")"
    
    add_code(call_code)
    add_code("")
    add_code("")
    add_code("if response.status_code == 200:")
    @indent_level += 1
    add_code("result = response.json()")
    @indent_level -= 1
    add_code("else:")
    @indent_level += 1
    add_code("result = None")
    @indent_level -= 1
    
    return "# HTTP #{http_method.upcase} request"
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
    
    case transform_type
    when "map"
      # array.map { |x| ... } -> [expr for x in array]
      old_code = @python_code.dup
      @python_code = []
      process_node(body) if body
      transform_expr = @python_code.last || var_name
      @python_code = old_code
      return "[#{transform_expr} for #{var_name} in #{array}]"
    when "filter"
      # array.select { |x| ... } -> [x for x in array if condition]
      old_code = @python_code.dup
      @python_code = []
      process_node(body) if body
      condition = @python_code.last || "True"
      @python_code = old_code
      return "[#{var_name} for #{var_name} in #{array} if #{condition}]"
    when "reject"
      # array.reject { |x| ... } -> [x for x in array if not condition]
      old_code = @python_code.dup
      @python_code = []
      process_node(body) if body
      condition = @python_code.last || "False"
      @python_code = old_code
      return "[#{var_name} for #{var_name} in #{array} if not (#{condition})]"
    end
  end

  def generate_final_code
    result = []
    result << "#!/usr/bin/env python3"
    result << ""
    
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
    if @python_code.any?
      result.concat(@python_code)
    end

    result.join("\n")
  end
end
