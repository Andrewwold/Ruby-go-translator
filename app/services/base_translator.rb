# Base Translator class with common functionality
# All language-specific translators should inherit from this

require 'set'

# Explicitly require concerns since Rails may not auto-load from app/services/concerns/
require_relative 'concerns/ast_parser'
require_relative 'concerns/api_call_translation'
require_relative 'concerns/string_interpolation'
require_relative 'concerns/block_transformation'

class BaseTranslator
  include AstParser
  include ApiCallTranslation
  include StringInterpolation
  include BlockTransformation

  def initialize(ruby_code = nil)
    @code = []
    @indent_level = 0
    @imports = Set.new
    @functions = []
    @in_function = false
    @ruby_code = ruby_code
    @unhandled_nodes = Set.new
    initialize_language_specific
  end

  def translate(ast)
    return default_empty_code if ast.nil?

    reset_state
    @unhandled_nodes.clear
    process_node(ast)
    generate_final_code
  end

  # Public methods for accessing translation state
  def get_unhandled_nodes
    @unhandled_nodes.to_a
  end

  def get_ruby_code
    @ruby_code
  end

  protected

  # Override in subclasses
  def initialize_language_specific
    # Language-specific initialization
  end

  def default_empty_code
    raise NotImplementedError, "Subclass must implement default_empty_code"
  end

  def reset_state
    @code = []
    @indent_level = 0
    @imports = Set.new(default_imports)
    @functions = []
    @in_function = false
  end

  def default_imports
    []
  end

  def code_array
    @code
  end

  alias_method :go_code, :code_array
  alias_method :python_code, :code_array
  alias_method :swift_code, :code_array
  alias_method :crystal_code, :code_array

  def add_code(line)
    indent = indent_string * @indent_level
    @code << "#{indent}#{line}" unless line.nil?
  end

  def indent_string
    "    "
  end

  def snake_to_camel(str)
    parts = str.split('_')
    parts[0] + parts[1..-1].map(&:capitalize).join
  end

  # Common node processing methods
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
    when :case
      process_case(node)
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
    when :sym
      process_symbol(node)
    when :kwbegin
      process_kwbegin(node)
    when :rescue
      process_rescue(node)
    when :ensure
      process_ensure(node)
    else
      @unhandled_nodes.add(node.type)
      add_code(unhandled_node_comment(node.type))
    end
  end

  def process_begin(node)
    node.children.each { |child| process_node(child) }
  end

  def process_number(node)
    node.children[0].to_s
  end

  def process_boolean(node)
    node.type == :true ? boolean_true : boolean_false
  end

  def process_nil(node)
    nil_value
  end

  def process_constant(node)
    node.children[0].to_s
  end

  def process_variable(node)
    var_name = node.children[0].to_s
    convert_variable_name(var_name)
  end

  def process_node_to_string(node)
    return nil_value if node.nil?
    
    case node.type
    when :int, :float
      node.children[0].to_s
    when :str, :dstr
      process_string(node)
    when :true, :false
      process_boolean(node)
    when :nil
      nil_value
    when :lvar, :ivar, :cvar, :gvar
      process_variable(node)
    when :const
      process_constant(node)
    when :sym
      process_symbol(node)
    when :send
      result = process_send(node)
      result.is_a?(String) ? result : unhandled_node_comment(:send)
    when :return
      value = node.children[0]
      value ? "return #{process_node_to_string(value)}" : "return"
    when :begin
      if node.children.any?
        process_node_to_string(node.children.last)
      else
        empty_block_comment
      end
    when :array
      process_array(node)
    when :irange, :erange
      process_range(node)
    when :op_asgn
      # For op_asgn, we need to handle it as a statement, not an expression
      # This should be processed by process_node, not process_node_to_string
      # But if it's called here, we'll return a string representation
      process_op_asgn_to_string(node)
    else
      # Try to process complex nodes
      old_code = @code.dup
      @code = []
      process_node(node)
      result = @code.join("; ")
      @code = old_code
      if result.length > 0
        result
      else
        @unhandled_nodes.add(node.type)
        unhandled_node_comment(node.type)
      end
    end
  end

  # Language-specific methods (override in subclasses)
  def boolean_true
    "true"
  end

  def boolean_false
    "false"
  end

  def nil_value
    "nil"
  end

  def convert_variable_name(var_name)
    var_name
  end

  def unhandled_node_comment(node_type)
    "# TODO: Unhandled node type: #{node_type}"
  end

  def empty_block_comment
    "# empty block"
  end

  # Abstract methods (must be implemented in subclasses)
  def process_def(node)
    raise NotImplementedError, "Subclass must implement process_def"
  end

  def process_send(node)
    raise NotImplementedError, "Subclass must implement process_send"
  end

  def process_if(node)
    raise NotImplementedError, "Subclass must implement process_if"
  end

  def process_case(node)
    raise NotImplementedError, "Subclass must implement process_case"
  end

  def process_loop(node)
    raise NotImplementedError, "Subclass must implement process_loop"
  end

  def process_return(node)
    raise NotImplementedError, "Subclass must implement process_return"
  end

  def process_string(node)
    raise NotImplementedError, "Subclass must implement process_string"
  end

  def process_block(node)
    raise NotImplementedError, "Subclass must implement process_block"
  end

  def process_class(node)
    raise NotImplementedError, "Subclass must implement process_class"
  end

  def process_module(node)
    raise NotImplementedError, "Subclass must implement process_module"
  end

  def process_assignment(node)
    raise NotImplementedError, "Subclass must implement process_assignment"
  end

  def process_array(node)
    raise NotImplementedError, "Subclass must implement process_array"
  end

  def process_hash(node)
    raise NotImplementedError, "Subclass must implement process_hash"
  end

  def process_range(node)
    raise NotImplementedError, "Subclass must implement process_range"
  end

  def process_op_asgn(node)
    raise NotImplementedError, "Subclass must implement process_op_asgn"
  end

  def process_symbol(node)
    # Ruby symbol :name -> string representation
    # Override in subclasses for language-specific handling
    symbol_name = node.children[0].to_s
    "\"#{symbol_name}\""
  end

  def process_kwbegin(node)
    raise NotImplementedError, "Subclass must implement process_kwbegin"
  end

  def process_rescue(node)
    raise NotImplementedError, "Subclass must implement process_rescue"
  end

  def process_ensure(node)
    raise NotImplementedError, "Subclass must implement process_ensure"
  end

  def process_op_asgn_to_string(node)
    # Helper method for converting op_asgn to string in expressions
    # Default implementation - subclasses can override
    var_node, op, value_node = node.children
    
    var_name = if var_node && (var_node.type == :lvasgn || var_node.type == :ivasgn)
                 var_node.children[0].to_s
               elsif var_node && (var_node.type == :lvar || var_node.type == :ivar)
                 var_node.children[0].to_s
               else
                 process_variable(var_node) if var_node
               end
    
    return unhandled_node_comment(:op_asgn) unless var_name
    
    op_symbol = op.to_s
    value_str = process_node_to_string(value_node)
    converted_var = convert_variable_name(var_name)
    
    "#{converted_var} #{op_symbol} #{value_str}"
  end

  def extract_arguments(args_node)
    return "" if args_node.nil? || args_node.type != :args
    
    args = []
    args_node.children.each do |arg|
      if arg.type == :arg
        arg_name = arg.children[0].to_s
        args << format_argument(arg_name)
      elsif arg.type == :optarg
        # Optional argument with default value: [:optarg, :name, default_value_node]
        arg_name = arg.children[0].to_s
        default_value = arg.children[1]
        default_str = default_value ? process_node_to_string(default_value) : nil
        args << format_optional_argument(arg_name, default_str)
      end
    end
    args.join(", ")
  end

  def format_optional_argument(arg_name, default_value)
    # Override in subclasses for language-specific optional argument formatting
    base_arg = format_argument(arg_name)
    default_value ? "#{base_arg} = #{default_value}" : base_arg
  end

  def format_argument(arg_name)
    # Override in subclasses for language-specific argument formatting
    convert_variable_name(arg_name)
  end

  def generate_final_code
    raise NotImplementedError, "Subclass must implement generate_final_code"
  end

  def process_api_call(node, receiver, method_name, args)
    raise NotImplementedError, "Subclass must implement process_api_call"
  end
end
