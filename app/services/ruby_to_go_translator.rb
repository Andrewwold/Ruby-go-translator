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
      parts = node.children.map do |child|
        if child.type == :str
          child.children[0]
        else
          "%v"
        end
      end
      # Simplified - would need more work for proper interpolation
      "\"#{node.children[0]&.children&.[](0) || ''}\""
    else
      "\"#{node.children[0]}\""
    end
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
        var_name = args.children[0].to_s if args
        var_name ||= "item"
        go_var = snake_to_camel(var_name)
        add_code("for _, #{go_var} := range #{array} {")
        @indent_level += 1
        process_node(body) if body
        @indent_level -= 1
        add_code("}")
        return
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
    when :str
      "\"#{node.children[0]}\""
    when :dstr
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
end
