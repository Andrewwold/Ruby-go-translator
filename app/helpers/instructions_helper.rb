module InstructionsHelper
  def render_markdown(content)
    # Simple markdown to HTML converter
    # Split into lines for processing
    lines = content.split("\n")
    html_lines = []
    in_code_block = false
    code_block_content = []
    code_block_lang = ''
    in_list = false
    list_type = nil
    
    lines.each_with_index do |line, index|
      stripped = line.strip
      
      # Code blocks
      if line.match?(/^```(\w*)/)
        if in_code_block
          # End code block
          html_lines << "<pre><code class=\"language-#{code_block_lang}\">#{h(code_block_content.join("\n"))}</code></pre>"
          code_block_content = []
          code_block_lang = ''
          in_code_block = false
        else
          # Start code block
          code_block_lang = $1
          in_code_block = true
        end
        next
      end
      
      if in_code_block
        code_block_content << line
        next
      end
      
      # Headers
      if stripped.start_with?('#')
        level = stripped.match(/^(#+)/)[1].length
        text = stripped.sub(/^#+\s+/, '')
        html_lines << "<h#{level}>#{text}</h#{level}>"
        in_list = false
        next
      end
      
      # Lists
      if stripped.match?(/^[-*]\s+/) || stripped.match?(/^\d+\.\s+/)
        list_tag = stripped.match?(/^\d+\./) ? 'ol' : 'ul'
        if !in_list || list_type != list_tag
          html_lines << "</#{list_type}>" if in_list
          html_lines << "<#{list_tag}>"
          in_list = true
          list_type = list_tag
        end
        text = stripped.sub(/^[-*]\s+/, '').sub(/^\d+\.\s+/, '')
        html_lines << "<li>#{process_inline_markdown(text)}</li>"
        next
      else
        if in_list
          html_lines << "</#{list_type}>"
          in_list = false
          list_type = nil
        end
      end
      
      # Empty lines
      if stripped.empty?
        html_lines << "<br>"
        next
      end
      
      # Tables
      if stripped.include?('|') && !stripped.match?(/^```/)
        # Table row
        cells = stripped.split('|').map(&:strip).reject(&:empty?)
        if cells.first.match?(/^[-:]+$/)
          # Header separator, skip or use for styling
          next
        else
          # Check if first row (header)
          if html_lines.last && html_lines.last.include?('<table')
            # Regular row
            html_lines << "<tr>#{cells.map { |c| "<td>#{process_inline_markdown(c)}</td>" }.join}</tr>"
          else
            # First row - create table with header
            html_lines << "<table><thead><tr>#{cells.map { |c| "<th>#{process_inline_markdown(c)}</th>" }.join}</tr></thead><tbody>"
          end
        end
        next
      end
      
      # Close table if needed
      if html_lines.last && html_lines.last.include?('</tr>') && !stripped.include?('|')
        html_lines << "</tbody></table>"
      end
      
      # Paragraphs
      html_lines << "<p>#{process_inline_markdown(stripped)}</p>"
    end
    
    # Close any open lists
    html_lines << "</#{list_type}>" if in_list
    
    # Close any open tables
    if html_lines.last && html_lines.last.include?('</tr>')
      html_lines << "</tbody></table>"
    end
    
    html_lines.join("\n").html_safe
  end
  
  def process_inline_markdown(text)
    # Inline code
    text = text.gsub(/`([^`]+)`/, '<code>\1</code>')
    
    # Bold
    text = text.gsub(/\*\*(.+?)\*\*/, '<strong>\1</strong>')
    
    # Italic
    text = text.gsub(/\*(.+?)\*/, '<em>\1</em>')
    
    # Links
    text = text.gsub(/\[([^\]]+)\]\(([^\)]+)\)/, '<a href="\2" target="_blank">\1</a>')
    
    text
  end
  
  def h(text)
    ERB::Util.html_escape(text)
  end
end

