require 'rails_helper'

RSpec.describe 'Translations API', type: :request do
  describe 'POST /translations/translate' do
    let(:valid_params) do
      {
        ruby_code: 'puts "hello"',
        target_language: 'go'
      }
    end

    it 'translates Ruby code to Go' do
      post '/translations/translate', params: valid_params, as: :json
      
      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json['success']).to be true
      expect(json['translated_code']).to be_present
      expect(json['target_language']).to eq('go')
    end

    it 'translates Ruby code to Python' do
      post '/translations/translate', params: valid_params.merge(target_language: 'python'), as: :json
      
      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json['success']).to be true
      expect(json['target_language']).to eq('python')
    end

    it 'returns validation results' do
      post '/translations/translate', params: valid_params, as: :json
      
      json = JSON.parse(response.body)
      expect(json).to have_key('valid')
      expect(json).to have_key('errors')
      expect(json).to have_key('warnings')
      expect(json).to have_key('enhanced_errors')
    end

    it 'returns error for blank code' do
      post '/translations/translate', params: { ruby_code: '', target_language: 'go' }, as: :json
      
      expect(response).to have_http_status(:unprocessable_entity)
      json = JSON.parse(response.body)
      # Response may not have 'success' key for blank code
      expect(json['error']).to be_present
    end

    it 'handles invalid Ruby syntax' do
      post '/translations/translate', params: {
        ruby_code: 'puts "unclosed',
        target_language: 'go'
      }, as: :json
      
      expect(response).to have_http_status(:unprocessable_entity)
      json = JSON.parse(response.body)
      expect(json['success']).to be false
      expect(json['error']).to be_present
    end
  end

  describe 'GET /' do
    it 'returns the main translation page' do
      get '/'
      expect(response).to have_http_status(:success)
    end
  end
end
