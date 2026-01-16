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
      result = TranslationService.new.translate(ruby_code, normalized_language, validate: true)
      
      render json: {
        translated_code: result[:code],
        original_code: result[:original_code],
        target_language: normalized_language,
        success: true,
        valid: result[:valid],
        errors: result[:errors],
        enhanced_errors: result[:enhanced_errors] || [],
        warnings: result[:warnings],
        lint_output: result[:lint_output]
      }
    rescue => e
      # Enhance the error message before returning
      enhanced_error = ErrorEnhancer.enhance_error(e.message, target_language || 'go', 'translation_error')
      
      render json: {
        error: enhanced_error[:message],
        enhanced_error: enhanced_error,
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
