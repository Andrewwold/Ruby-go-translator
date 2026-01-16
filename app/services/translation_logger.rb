# Translation Logger Service
# Logs untranslatable code and missing translation features for analysis

require 'json'
require 'fileutils'
require 'digest'
require 'set'

class TranslationLogger
  LOG_DIR = Rails.root.join('log', 'translation_gaps')
  LOG_FILE = LOG_DIR.join('untranslatable_code.jsonl')
  STATS_FILE = LOG_DIR.join('translation_stats.json')

  class << self
    def log_untranslatable(ruby_code, target_language, unhandled_nodes, error_message = nil)
      ensure_log_directory
      
      entry = {
        timestamp: Time.current.iso8601,
        target_language: target_language,
        ruby_code: ruby_code,
        unhandled_nodes: unhandled_nodes.uniq,
        error_message: error_message,
        code_hash: Digest::SHA256.hexdigest(ruby_code)
      }
      
      # Append to JSONL file
      File.open(LOG_FILE, 'a') do |f|
        f.puts(entry.to_json)
      end
      
      # Update statistics
      update_stats(target_language, unhandled_nodes)
      
      entry
    end

    def log_error(ruby_code, target_language, error_message, error_class = nil)
      ensure_log_directory
      
      entry = {
        timestamp: Time.current.iso8601,
        target_language: target_language,
        ruby_code: ruby_code,
        error_message: error_message,
        error_class: error_class,
        code_hash: Digest::SHA256.hexdigest(ruby_code)
      }
      
      File.open(LOG_FILE, 'a') do |f|
        f.puts(entry.to_json)
      end
      
      entry
    end

    def get_recent_logs(limit = 100)
      ensure_log_directory
      return [] unless File.exist?(LOG_FILE)
      
      logs = []
      File.readlines(LOG_FILE).last(limit).each do |line|
        begin
          logs << JSON.parse(line)
        rescue JSON::ParserError
          next
        end
      end
      logs.reverse
    end

    def get_stats
      ensure_log_directory
      return {} unless File.exist?(STATS_FILE)
      
      begin
        JSON.parse(File.read(STATS_FILE))
      rescue JSON::ParserError
        {}
      end
    end

    def get_unhandled_nodes_by_language(language = nil)
      ensure_log_directory
      return {} unless File.exist?(LOG_FILE)
      
      node_counts = {}
      
      File.readlines(LOG_FILE).each do |line|
        begin
          entry = JSON.parse(line)
          next if language && entry['target_language'] != language
          
          if entry['unhandled_nodes']
            entry['unhandled_nodes'].each do |node_type|
              node_counts[node_type] ||= 0
              node_counts[node_type] += 1
            end
          end
        rescue JSON::ParserError
          next
        end
      end
      
      node_counts.sort_by { |_, count| -count }.to_h
    end

    def get_code_samples_for_node(node_type, limit = 10)
      ensure_log_directory
      return [] unless File.exist?(LOG_FILE)
      
      samples = []
      
      File.readlines(LOG_FILE).reverse.each do |line|
        begin
          entry = JSON.parse(line)
          if entry['unhandled_nodes'] && entry['unhandled_nodes'].include?(node_type)
            samples << {
              ruby_code: entry['ruby_code'],
              target_language: entry['target_language'],
              timestamp: entry['timestamp']
            }
            break if samples.length >= limit
          end
        rescue JSON::ParserError
          next
        end
      end
      
      samples
    end

    def clear_logs
      ensure_log_directory
      File.delete(LOG_FILE) if File.exist?(LOG_FILE)
      File.delete(STATS_FILE) if File.exist?(STATS_FILE)
    end

    def export_logs(format = :json)
      ensure_log_directory
      return nil unless File.exist?(LOG_FILE)
      
      logs = get_recent_logs(10000) # Get all logs
      
      case format
      when :json
        logs.to_json
      when :csv
        require 'csv'
        CSV.generate do |csv|
          csv << ['Timestamp', 'Language', 'Unhandled Nodes', 'Error', 'Code Hash', 'Ruby Code']
          logs.each do |log|
            csv << [
              log['timestamp'],
              log['target_language'],
              log['unhandled_nodes']&.join(', ') || '',
              log['error_message'] || '',
              log['code_hash'],
              log['ruby_code']&.gsub(/\n/, ' ') || ''
            ]
          end
        end
      when :markdown
        markdown = "# Translation Gaps Report\n\n"
        markdown += "Generated: #{Time.current.iso8601}\n\n"
        
        # Summary by language
        stats = get_stats
        markdown += "## Summary by Language\n\n"
        stats.each do |lang, data|
          markdown += "### #{lang.upcase}\n\n"
          markdown += "- Total untranslatable examples: #{data['total_count'] || 0}\n"
          markdown += "- Unique unhandled node types: #{data['unique_nodes']&.length || 0}\n\n"
        end
        
        # Top unhandled nodes
        markdown += "## Top Unhandled Node Types\n\n"
        all_nodes = get_unhandled_nodes_by_language
        all_nodes.first(20).each do |node_type, count|
          markdown += "- `#{node_type}`: #{count} occurrences\n"
        end
        
        # Code samples
        markdown += "\n## Code Samples\n\n"
        all_nodes.first(10).each do |node_type, _|
          samples = get_code_samples_for_node(node_type, 3)
          next if samples.empty?
          
          markdown += "### #{node_type}\n\n"
          samples.each_with_index do |sample, idx|
            markdown += "#### Sample #{idx + 1} (#{sample[:target_language]})\n\n"
            markdown += "```ruby\n#{sample[:ruby_code]}\n```\n\n"
          end
        end
        
        markdown
      else
        logs.to_json
      end
    end

    private

    def ensure_log_directory
      FileUtils.mkdir_p(LOG_DIR) unless Dir.exist?(LOG_DIR)
    end

    def update_stats(target_language, unhandled_nodes)
      stats = get_stats
      stats[target_language] ||= {
        'total_count' => 0,
        'unique_nodes' => Set.new,
        'last_updated' => Time.current.iso8601
      }
      
      stats[target_language]['total_count'] += 1
      stats[target_language]['unique_nodes'].merge(unhandled_nodes)
      stats[target_language]['last_updated'] = Time.current.iso8601
      
      # Convert Set to Array for JSON serialization
      stats[target_language]['unique_nodes'] = stats[target_language]['unique_nodes'].to_a
      
      File.write(STATS_FILE, JSON.pretty_generate(stats))
    end
  end
end
