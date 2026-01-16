require 'rails_helper'

RSpec.describe 'Instructions Pages', type: :request do
  describe 'GET /instructions/go' do
    it 'returns success' do
      get '/instructions/go'
      expect(response).to have_http_status(:success)
    end
  end

  describe 'GET /instructions/python' do
    it 'returns success' do
      get '/instructions/python'
      expect(response).to have_http_status(:success)
    end
  end

  describe 'GET /instructions/swift' do
    it 'returns success' do
      get '/instructions/swift'
      expect(response).to have_http_status(:success)
    end
  end

  describe 'GET /instructions/crystal' do
    it 'returns success' do
      get '/instructions/crystal'
      expect(response).to have_http_status(:success)
    end
  end
end
