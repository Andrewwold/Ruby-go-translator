class TranslationLogsController < ApplicationController
  def index
    @logs = TranslationLogger.get_recent_logs(100)
    @stats = TranslationLogger.get_stats
    @unhandled_nodes = TranslationLogger.get_unhandled_nodes_by_language
  end

  def show_node
    @node_type = params[:node_type]
    @samples = TranslationLogger.get_code_samples_for_node(@node_type, 20)
  end

  def export
    format = params[:format]&.to_sym || :json
    
    case format
    when :json, :csv, :markdown
      data = TranslationLogger.export_logs(format)
      send_data data, 
        filename: "translation_gaps_#{Time.current.strftime('%Y%m%d_%H%M%S')}.#{format}",
        type: mime_type_for_format(format),
        disposition: 'attachment'
    else
      redirect_to translation_logs_path, alert: 'Invalid format'
    end
  end

  def clear
    TranslationLogger.clear_logs
    redirect_to translation_logs_path, notice: 'Logs cleared successfully'
  end

  private

  def mime_type_for_format(format)
    case format
    when :json
      'application/json'
    when :csv
      'text/csv'
    when :markdown
      'text/markdown'
    else
      'text/plain'
    end
  end
end
