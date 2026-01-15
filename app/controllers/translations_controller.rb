class TranslationsController < ApplicationController
  def index
    # Main interface page
  end

  def translate
    ruby_code = params[:ruby_code]
    
    if ruby_code.blank?
      render json: { error: "Ruby code cannot be blank" }, status: :unprocessable_entity
      return
    end

    begin
      go_code = TranslationService.ruby_to_go(ruby_code)
      render json: { 
        go_code: go_code,
        success: true
      }
    rescue => e
      render json: { 
        error: "Translation error: #{e.message}",
        success: false
      }, status: :unprocessable_entity
    end
  end
end
