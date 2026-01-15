class TranslationsController < ApplicationController
  def index
    # Main interface page
    @examples = CodeExamples.list_for_display
  end

  def translate
    ruby_code = params[:ruby_code]
    target_language = params[:target_language] || 'go'
    
    if ruby_code.blank?
      render json: { error: "Ruby code cannot be blank" }, status: :unprocessable_entity
      return
    end

    begin
      normalized_language = normalize_language(target_language)
      translated_code = TranslationService.new.translate(ruby_code, normalized_language)
      
      render json: { 
        translated_code: translated_code,
        target_language: normalized_language,
        success: true
      }
    rescue => e
      render json: { 
        error: "Translation error: #{e.message}",
        success: false
      }, status: :unprocessable_entity
    end
  end

  private

  def normalize_language(language)
    case language.to_s.downcase
    when 'python', 'py'
      'python'
    when 'go', 'golang'
      'go'
    when 'swift'
      'swift'
    when 'crystal'
      'crystal'
    else
      raise ArgumentError, "Unsupported target language: #{language}"
    end
  end
end
