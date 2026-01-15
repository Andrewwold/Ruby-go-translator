# AST Parser concern for parsing Ruby code
module AstParser
  extend ActiveSupport::Concern

  private

  def parse_ruby_ast(ruby_code)
    require 'parser/current'
    buffer = Parser::Source::Buffer.new('(string)')
    buffer.source = ruby_code
    parser = Parser::CurrentRuby.new
    parser.parse(buffer)
  end
end
