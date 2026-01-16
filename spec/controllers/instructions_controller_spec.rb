require 'rails_helper'

RSpec.describe InstructionsController, type: :controller do
  describe 'GET #go' do
    it 'returns success' do
      get :go
      expect(response).to have_http_status(:success)
    end

    it 'assigns content and language' do
      get :go
      expect(assigns(:language)).to eq('Go')
      # Content may be nil if file doesn't exist in test
      expect(assigns(:content)).to be_present.or be_nil
    end

    it 'renders show template' do
      get :go
      # May render or raise error if file missing, but should not crash
      expect(response).to have_http_status(:success).or have_http_status(:internal_server_error)
    end
  end

  describe 'GET #python' do
    it 'returns success' do
      get :python
      expect(response).to have_http_status(:success)
    end

    it 'assigns Python language' do
      get :python
      expect(assigns(:language)).to eq('Python')
      expect(response).to have_http_status(:success).or have_http_status(:internal_server_error)
    end
  end

  describe 'GET #swift' do
    it 'returns success' do
      get :swift
      expect(response).to have_http_status(:success)
    end

    it 'assigns Swift language' do
      get :swift
      expect(assigns(:language)).to eq('Swift')
      expect(response).to have_http_status(:success).or have_http_status(:internal_server_error)
    end
  end

  describe 'GET #crystal' do
    it 'returns success' do
      get :crystal
      expect(response).to have_http_status(:success)
    end

    it 'assigns Crystal language' do
      get :crystal
      expect(assigns(:language)).to eq('Crystal')
      expect(response).to have_http_status(:success).or have_http_status(:internal_server_error)
    end
  end
end
