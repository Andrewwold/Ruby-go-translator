# Ruby to Crystal AST Translator
# This class handles the actual translation of Ruby AST nodes to Crystal code
# Crystal has very similar syntax to Ruby, so many translations are straightforward

require 'set'

class RubyToCrystalTranslator
  def initialize(ruby_code = nil)
    @crystal_code = []
    @indent_level = 0
    @requires = Set.new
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
    return "# Empty translation\n" if ast.nil?

    @crystal_code = []
    @indent_level = 0
    @requires = Set.new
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
    
    # Determine return type (Crystal uses type inference, but we can add explicit types)
    return_type = infer_return_type(body)
    return_clause = return_type ? " : #{return_type}" : ""

    # Process function body first
    old_in_function = @in_function
    old_crystal_code = @crystal_code.dup
    old_indent = @indent_level
    @crystal_code = []
    @in_function = true
    @indent_level = 1

    if body
      process_node(body)
      
      # If body is a single expression, convert it to a return statement
      # Crystal automatically returns the last expression, but we can be explicit
      if body.type != :begin && @crystal_code.empty?
        # Single expression - convert to return statement
        expr_str = process_node_to_string(body)
        add_code("return #{expr_str}")
      elsif body.type == :begin && @crystal_code.empty? && body.children.any?
        # Begin block with expressions but no statements - return the last expression
        last_expr = body.children.last
        if last_expr && last_expr.type != :return
          expr_str = process_node_to_string(last_expr)
          add_code("return #{expr_str}")
        end
      elsif @crystal_code.any? && !@crystal_code.last.include?("return")
        # Check if the last line is an expression that should be returned
        last_line = @crystal_code.last
        unless last_line.match?(/^(if|for|while|def|class|return|module|require)/)
          # It's likely an expression - wrap it in return
          @crystal_code[-1] = "  return #{last_line.strip}"
        end
      end
    end

    body_code = @crystal_code.join("\n")
    
    func_code = []
    func_code << "def #{method_name}(#{arg_list})#{return_clause}"
    if body_code.length > 0
      func_code << body_code
    else
      func_code << "  # Empty function"
    end
    func_code << "end"
    
    @functions << {
      name: method_name,
      args: arg_list,
      return_type: return_type,
      code: func_code.join("\n")
    }

    # Restore state
    @crystal_code = old_crystal_code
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
      add_code("puts #{args_str}")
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
      return "#{receiver_str}.size"
    # Random number generation
    when :rand
      @requires.add('random')
      if receiver.nil?
        # rand -> Random.rand
        return "Random.rand"
      elsif args.empty?
        # n.rand -> Random.rand(n)
        n = process_node_to_string(receiver)
        return "Random.rand(#{n})"
      else
        # rand(max) -> Random.rand(max)
        max = process_node_to_string(args[0])
        return "Random.rand(#{max})"
      end
    # Array/String methods
    when :reverse
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.reverse"
    when :map, :collect
      return process_array_transform(node, receiver, args, "map")
    when :select, :find_all
      return process_array_transform(node, receiver, args, "select")
    when :reject
      return process_array_transform(node, receiver, args, "reject")
    when :first
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}.first"
      else
        n = process_node_to_string(args[0])
        return "#{receiver_str}.first(#{n})"
      end
    when :last
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}.last"
      else
        n = process_node_to_string(args[0])
        return "#{receiver_str}.last(#{n})"
      end
    when :join
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}.join"
      else
        separator = process_node_to_string(args[0])
        return "#{receiver_str}.join(#{separator})"
      end
    when :include?
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{receiver_str}.includes?(#{value})"
    when :empty?
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.empty?"
    # String methods
    when :upcase, :downcase, :capitalize
      receiver_str = process_node_to_string(receiver)
      case method_name
      when :upcase
        return "#{receiver_str}.upcase"
      when :downcase
        return "#{receiver_str}.downcase"
      when :capitalize
        return "#{receiver_str}.capitalize"
      end
    when :split
      receiver_str = process_node_to_string(receiver)
      if args.empty?
        return "#{receiver_str}.split"
      else
        separator = process_node_to_string(args[0])
        return "#{receiver_str}.split(#{separator})"
      end
    when :strip, :lstrip, :rstrip
      receiver_str = process_node_to_string(receiver)
      case method_name
      when :strip
        return "#{receiver_str}.strip"
      when :lstrip
        return "#{receiver_str}.lstrip"
      when :rstrip
        return "#{receiver_str}.rstrip"
      end
    when :gsub, :sub
      receiver_str = process_node_to_string(receiver)
      pattern = process_node_to_string(args[0])
      replacement = process_node_to_string(args[1])
      if method_name == :gsub
        return "#{receiver_str}.gsub(#{pattern}, #{replacement})"
      else
        return "#{receiver_str}.sub(#{pattern}, #{replacement})"
      end
    # Type conversions
    when :to_i, :to_int
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.to_i"
    when :to_s, :to_str
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.to_s"
    when :to_f, :to_float
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.to_f"
    # Array operations
    when :push, :<<
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{receiver_str} << #{value}"
    when :pop
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.pop"
    when :shift
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.shift"
    when :unshift
      receiver_str = process_node_to_string(receiver)
      value = process_node_to_string(args[0])
      return "#{receiver_str}.unshift(#{value})"
    when :sort
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.sort"
    when :uniq, :uniq!
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.uniq"
    when :compact
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.compact"
    # Hash methods
    when :keys
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.keys"
    when :values
      receiver_str = process_node_to_string(receiver)
      return "#{receiver_str}.values"
    when :has_key?, :key?
      receiver_str = process_node_to_string(receiver)
      key = process_node_to_string(args[0])
      return "#{receiver_str}.has_key?(#{key})"
    when :merge, :merge!
      receiver_str = process_node_to_string(receiver)
      other = process_node_to_string(args[0])
      return "#{receiver_str}.merge(#{other})"
    else
      # Generic method call - Crystal syntax is very similar to Ruby
      receiver_str = receiver ? "#{process_node_to_string(receiver)}." : ""
      args_str = args.map { |arg| process_node_to_string(arg) }.join(", ")
      return "#{receiver_str}#{method_name}(#{args_str})"
    end
  end

  def process_if(node)
    condition, true_branch, false_branch = node.children

    cond_str = process_node_to_string(condition)
    
    add_code("if #{cond_str}")
    @indent_level += 1
    process_node(true_branch) if true_branch
    @indent_level -= 1
    
    if false_branch
      add_code("else")
      @indent_level += 1
      process_node(false_branch)
      @indent_level -= 1
    end
    
    add_code("end")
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
      add_code("case #{expr_str}")
    else
      add_code("case")
    end
    
    @indent_level += 1
    
    when_clauses.each do |when_node|
      next unless when_node.type == :when
      
      conditions, body = when_node.children
      
      # Handle multiple conditions in when clause
      if conditions && conditions.type == :array
        conditions.children.each do |cond|
          cond_str = process_node_to_string(cond)
          add_code("when #{cond_str}")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
        end
      else
        cond_str = process_node_to_string(conditions)
        add_code("when #{cond_str}")
        @indent_level += 1
        process_node(body) if body
        @indent_level -= 1
      end
    end
    
    if else_clause
      add_code("else")
      @indent_level += 1
      process_node(else_clause)
      @indent_level -= 1
    end
    
    @indent_level -= 1
    add_code("end")
  end

  def process_loop(node)
    condition, body = node.children
    loop_type = node.type == :while ? "while" : "until"
    
    cond_str = process_node_to_string(condition)
    
    add_code("#{loop_type} #{cond_str}")
    @indent_level += 1
    process_node(body) if body
    @indent_level -= 1
    add_code("end")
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
    # Crystal uses snake_case like Ruby, so keep the same
    var_name
  end

  def process_number(node)
    node.children[0].to_s
  end

  def process_string(node)
    if node.type == :dstr
      # Interpolated string - Crystal uses same syntax as Ruby!
      return process_interpolated_string(node)
    else
      # Regular string literal
      escaped = escape_string(node.children[0])
      "\"#{escaped}\""
    end
  end

  def process_interpolated_string(node)
    # Crystal uses the same string interpolation syntax as Ruby: #{expression}
    format_parts = []
    
    node.children.each do |child|
      if child.type == :str
        # Literal string part
        escaped = escape_string(child.children[0])
        format_parts << escaped
      else
        # Interpolated expression - Crystal uses same syntax!
        expr_str = process_node_to_string(child)
        format_parts << "\#{#{expr_str}}"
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
    # Ruby blocks - Crystal uses very similar syntax!
    send_node, args, body = node.children
    
    if send_node&.type == :send
      method_name = send_node.children[1]
      case method_name
      when :times
        # n.times { } -> n.times { } (same syntax!)
        n = process_node_to_string(send_node.children[0])
        var_name = args&.children&.[](0)&.children&.[](0)&.to_s || "i"
        add_code("#{n}.times do |#{var_name}|")
        @indent_level += 1
        process_node(body) if body
        @indent_level -= 1
        add_code("end")
        return
      when :each
        # array.each { |x| } -> array.each { |x| } (same syntax!)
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
          add_code("(#{start_str}..#{end_str}).each do |#{var_name}|")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
          add_code("end")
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
          add_code("#{receiver_str}.each do |#{key_name}, #{value_name}|")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
          add_code("end")
          return
        else
          # Array iteration: array.each { |x| }
          var_name = if args && args.children && args.children[0] && args.children[0].children
                      args.children[0].children[0].to_s
                    else
                      "item"
                    end
          add_code("#{receiver_str}.each do |#{var_name}|")
          @indent_level += 1
          process_node(body) if body
          @indent_level -= 1
          add_code("end")
          return
        end
      when :map, :collect
        return process_block_transform(node, send_node, args, body, "map")
      when :select, :find_all
        return process_block_transform(node, send_node, args, body, "select")
      when :reject
        return process_block_transform(node, send_node, args, body, "reject")
      end
    end
    
    # Generic block - Crystal uses same syntax
    add_code("do")
    @indent_level += 1
    process_node(body) if body
    @indent_level -= 1
    add_code("end")
  end

  def process_class(node)
    # Ruby classes -> Crystal classes (very similar syntax)
    class_name = node.children[0].children[0].to_s
    body = node.children[2]
    
    add_code("class #{class_name}")
    @indent_level += 1
    if body
      process_node(body)
    else
      add_code("# Empty class")
    end
    @indent_level -= 1
    add_code("end")
  end

  def process_module(node)
    # Ruby modules -> Crystal modules (same syntax!)
    module_name = node.children[0].children[0].to_s
    add_code("module #{module_name}")
    @indent_level += 1
    process_node(node.children[1]) if node.children[1]
    @indent_level -= 1
    add_code("end")
  end

  def process_constant(node)
    node.children[0].to_s
  end

  def process_assignment(node)
    var_name = node.children[0].to_s
    value = node.children[1]
    
    # Handle ternary operator (if node used as value) - Crystal supports ternary!
    if value && value.type == :if
      condition, true_branch, false_branch = value.children
      cond_str = process_node_to_string(condition)
      true_str = process_node_to_string(true_branch)
      false_str = process_node_to_string(false_branch)
      
      # Crystal ternary: condition ? value_if_true : value_if_false (same as Ruby!)
      add_code("#{var_name} = #{cond_str} ? #{true_str} : #{false_str}")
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
    
    # Crystal uses same assignment syntax as Ruby
    add_code("#{var_name} = #{value_str}")
  end

  def process_array(node)
    elements = node.children.map { |child| process_node_to_string(child) }
    "[#{elements.join(", ")}]"
  end

  def process_range(node)
    # Ruby range (1..5) -> Crystal (1..5) (same syntax!)
    start_val, end_val = node.children
    start_str = process_node_to_string(start_val)
    end_str = process_node_to_string(end_val)
    "(#{start_str}..#{end_str})"
  end

  def process_op_asgn(node)
    # Ruby i += 1 -> Crystal i += 1 (same syntax!)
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
    # Ruby hash -> Crystal hash (same syntax!)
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
    # Ruby symbol :name -> Crystal symbol :name (same syntax!)
    symbol_name = node.children[0].to_s
    ":#{symbol_name}"
  end

  def process_kwbegin(node)
    # Ruby begin...rescue...ensure...end
    # Crystal uses the same syntax!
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
    # Crystal: begin...rescue...ensure...end (same syntax!)
    body = node.children[0]
    resbodies = node.children[1..-1].select { |c| c && c.type == :resbody }
    ensure_clause = node.children.find { |c| c && c.type == :ensure } || ensure_node
    
    add_code("begin")
    @indent_level += 1
    process_node(body) if body
    @indent_level -= 1
    
    # Handle rescue clauses
    resbodies.each do |resbody|
      # resbody structure: [exception_classes, exception_var, rescue_body]
      exception_classes = resbody.children[0]
      exception_var = resbody.children[1]
      rescue_body = resbody.children[2]
      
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
        
        if exception_var && exception_var.type == :lvasgn
          var_name = exception_var.children[0].to_s
          add_code("rescue #{exception_name} => #{var_name}")
        else
          add_code("rescue #{exception_name}")
        end
      elsif exception_var && exception_var.type == :lvasgn
        var_name = exception_var.children[0].to_s
        add_code("rescue => #{var_name}")
      else
        add_code("rescue")
      end
      
      @indent_level += 1
      process_node(rescue_body) if rescue_body
      @indent_level -= 1
    end
    
    # Handle ensure
    if ensure_clause && ensure_clause.children[0]
      add_code("ensure")
      @indent_level += 1
      process_node(ensure_clause.children[0])
      @indent_level -= 1
    end
    
    add_code("end")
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

  def infer_return_type(body)
    return nil unless body
    
    # Crystal has type inference, but we can add explicit types
    if body.type == :int || (body.type == :send && body.children[1] == :to_i)
      "Int32"
    elsif body.type == :float || (body.type == :send && body.children[1] == :to_f)
      "Float64"
    elsif body.type == :str || body.type == :dstr
      "String"
    elsif body.type == :true || body.type == :false
      "Bool"
    else
      nil # Crystal will infer the type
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
      old_code = @crystal_code.dup
      @crystal_code = []
      process_node(node)
      result = @crystal_code.join("; ")
      @crystal_code = old_code
      result.length > 0 ? result : "# #{node.type}"
    end
  end

  def add_code(line)
    indent = "  " * @indent_level
    @crystal_code << "#{indent}#{line}" unless line.nil?
  end

  def escape_string(str)
    # Escape special characters for Crystal string literals (same as Ruby)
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
    @requires.add('http/client')
    
    http_method = method_name.to_s.upcase
    
    # Extract URL and options
    url = args[0] ? process_node_to_string(args[0]) : '""'
    options = args[1] if args.length > 1
    
    # Generate Crystal HTTP::Client code
    add_code("# HTTP #{http_method} request")
    add_code("require \"http/client\"")
    add_code("require \"json\"")
    add_code("")
    add_code("client = HTTP::Client.new(URI.parse(#{url}))")
    
    headers_pairs = []
    body_value = nil
    
    if options && options.type == :hash
      options.children.each_slice(2) do |key_node, value_node|
        key = process_node_to_string(key_node)
        if key.include?("header") || key.include?("Header")
          headers_pairs << "#{key} => #{process_node_to_string(value_node)}"
        elsif key.include?("body") || key.include?("Body")
          body_value = process_node_to_string(value_node)
        end
      end
    end
    
    if headers_pairs.any?
      add_code("headers = HTTP::Headers{#{headers_pairs.join(", ")}}")
    end
    
    if body_value
      add_code("body = #{body_value}.to_json")
    end
    
    add_code("response = client.#{http_method.downcase}(#{url}")
    if headers_pairs.any?
      add_code("  headers: headers,")
    end
    if body_value
      add_code("  body: body,")
    end
    add_code(")")
    add_code("puts response.body")
    
    return "# HTTP #{http_method} request"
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
      # array.map { |x| ... } -> array.map { |x| ... } (same syntax!)
      old_code = @crystal_code.dup
      @crystal_code = []
      process_node(body) if body
      transform_expr = @crystal_code.last || var_name
      @crystal_code = old_code
      return "#{array}.map { |#{var_name}| #{transform_expr} }"
    when "select"
      # array.select { |x| ... } -> array.select { |x| ... } (same syntax!)
      old_code = @crystal_code.dup
      @crystal_code = []
      process_node(body) if body
      condition = @crystal_code.last || "true"
      @crystal_code = old_code
      return "#{array}.select { |#{var_name}| #{condition} }"
    when "reject"
      # array.reject { |x| ... } -> array.reject { |x| ... } (same syntax!)
      old_code = @crystal_code.dup
      @crystal_code = []
      process_node(body) if body
      condition = @crystal_code.last || "false"
      @crystal_code = old_code
      return "#{array}.reject { |#{var_name}| #{condition} }"
    end
  end

  def generate_final_code
    result = []
    
    if @requires.any?
      requires_list = @requires.sort.map { |req| "require \"#{req}\"" }.join("\n")
      result << requires_list
      result << ""
    end

    # Add functions
    @functions.each do |func|
      result << func[:code]
      result << ""
    end

    # Add main code
    if @crystal_code.any?
      result.concat(@crystal_code)
    end

    result.join("\n")
  end
end
