# String Interpolation concern for handling Ruby string interpolation
module StringInterpolation
  extend ActiveSupport::Concern

  private

  def process_interpolated_string(node)
    # Override in subclasses for language-specific implementation
    raise NotImplementedError, "Subclass must implement process_interpolated_string"
  end

  def escape_string(str)
    # Override in subclasses for language-specific escaping
    str.to_s.gsub('\\', '\\\\')
       .gsub('"', '\\"')
       .gsub("\n", "\\n")
       .gsub("\t", "\\t")
       .gsub("\r", "\\r")
  end
end
