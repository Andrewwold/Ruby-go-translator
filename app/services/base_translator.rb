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

  def initialize
    @code = []
    @indent_level = 0
    @imports = Set.new
    @functions = []
    @in_function = false
    initialize_language_specific
  end

  def translate(ast)
    return default_empty_code if ast.nil?

    reset_state
    process_node(ast)
    generate_final_code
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
    else
      # Try to process complex nodes
      old_code = @code.dup
      @code = []
      process_node(node)
      result = @code.join("; ")
      @code = old_code
      result.length > 0 ? result : unhandled_node_comment(node.type)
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

  def extract_arguments(args_node)
    return "" if args_node.nil? || args_node.type != :args
    
    args = []
    args_node.children.each do |arg|
      if arg.type == :arg
        arg_name = arg.children[0].to_s
        args << format_argument(arg_name)
      end
    end
    args.join(", ")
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
