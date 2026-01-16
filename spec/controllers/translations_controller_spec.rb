require 'rails_helper'

RSpec.describe TranslationsController, type: :controller do
  describe 'GET #index' do
    it 'returns success' do
      get :index
      expect(response).to have_http_status(:success)
    end

    it 'assigns examples' do
      get :index
      # Examples should be an array from CodeExamples.list_for_display
      examples = assigns(:examples)
      expect(examples).to be_an(Array)
      expect(examples).not_to be_empty
    end
  end

  describe 'POST #translate' do
    let(:valid_params) do
      {
        ruby_code: 'puts "hello"',
        target_language: 'go'
      }
    end

    it 'translates Ruby to Go' do
      post :translate, params: valid_params, as: :json
      
      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json['success']).to be true
      expect(json['translated_code']).to be_present
    end

    it 'translates Ruby to Python' do
      post :translate, params: valid_params.merge(target_language: 'python'), as: :json
      
      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json['success']).to be true
      expect(json['translated_code']).to be_present
    end

    it 'translates Ruby to Swift' do
      post :translate, params: valid_params.merge(target_language: 'swift'), as: :json
      
      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json['success']).to be true
    end

    it 'translates Ruby to Crystal' do
      post :translate, params: valid_params.merge(target_language: 'crystal'), as: :json
      
      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json['success']).to be true
    end

    it 'returns error for blank code' do
      post :translate, params: { ruby_code: '', target_language: 'go' }, as: :json
      
      expect(response).to have_http_status(:unprocessable_entity)
      json = JSON.parse(response.body)
      # Response may not have 'success' key for blank code
      expect(json['error']).to be_present
    end

    it 'returns error for unsupported language' do
      post :translate, params: { ruby_code: 'puts "hello"', target_language: 'javascript' }, as: :json
      
      expect(response).to have_http_status(:unprocessable_entity)
      json = JSON.parse(response.body)
      expect(json['success']).to be false
    end

    it 'includes validation results' do
      post :translate, params: valid_params, as: :json
      
      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json).to have_key('valid')
      expect(json).to have_key('errors')
      expect(json).to have_key('warnings')
      expect(json).to have_key('enhanced_errors')
    end

    it 'handles invalid Ruby syntax' do
      post :translate, params: { 
        ruby_code: 'puts "unclosed string', 
        target_language: 'go' 
      }, as: :json
      
      expect(response).to have_http_status(:unprocessable_entity)
      json = JSON.parse(response.body)
      expect(json['success']).to be false
      expect(json['error']).to be_present
    end

    it 'normalizes language aliases' do
      post :translate, params: valid_params.merge(target_language: 'golang'), as: :json
      
      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json['success']).to be true
    end

    it 'defaults to Go when language not specified' do
      post :translate, params: { ruby_code: 'puts "hello"' }, as: :json
      
      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json['target_language']).to eq('go')
    end

    it 'includes enhanced error when translation fails' do
      allow(TranslationService).to receive(:new).and_raise(StandardError.new("Test error"))
      
      post :translate, params: valid_params, as: :json
      
      expect(response).to have_http_status(:unprocessable_entity)
      json = JSON.parse(response.body)
      expect(json['enhanced_error']).to be_present
      expect(json['enhanced_error']).to have_key('suggestions')
      expect(json['enhanced_error']).to have_key('documentation_links')
    end
  end
end
