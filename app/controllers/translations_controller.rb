class TranslationsController < ApplicationController
  def index
    # Main interface page
  end

  def translate
    ruby_code = params[:ruby_code]
    target_language = params[:target_language] || 'go'
    
    if ruby_code.blank?
      render json: { error: "Ruby code cannot be blank" }, status: :unprocessable_entity
      return
    end

    begin
      case target_language.downcase
      when 'python', 'py'
        translated_code = TranslationService.ruby_to_python(ruby_code)
        render json: { 
          translated_code: translated_code,
          target_language: 'python',
          success: true
        }
      when 'go', 'golang'
        translated_code = TranslationService.ruby_to_go(ruby_code)
        render json: { 
          translated_code: translated_code,
          target_language: 'go',
          success: true
        }
      when 'swift'
        translated_code = TranslationService.ruby_to_swift(ruby_code)
        render json: { 
          translated_code: translated_code,
          target_language: 'swift',
          success: true
        }
      when 'crystal'
        translated_code = TranslationService.ruby_to_crystal(ruby_code)
        render json: { 
          translated_code: translated_code,
          target_language: 'crystal',
          success: true
        }
      else
        render json: { 
          error: "Unsupported target language: #{target_language}",
          success: false
        }, status: :unprocessable_entity
      end
    rescue => e
      render json: { 
        error: "Translation error: #{e.message}",
        success: false
      }, status: :unprocessable_entity
    end
  end
end
