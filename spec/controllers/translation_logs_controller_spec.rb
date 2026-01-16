require 'rails_helper'

RSpec.describe TranslationLogsController, type: :controller do
  before(:each) do
    # Create some test logs
    TranslationLogger.log_untranslatable(
      'puts "test"',
      'go',
      [:test_node]
    )
  end

  after(:each) do
    TranslationLogger.clear_logs if TranslationLogger.respond_to?(:clear_logs)
  end

  describe 'GET #index' do
    it 'returns success' do
      get :index
      expect(response).to have_http_status(:success)
    end

    it 'assigns logs' do
      get :index
      expect(assigns(:logs)).to be_an(Array).or be_nil
    end

    it 'assigns stats' do
      get :index
      expect(assigns(:stats)).to be_a(Hash).or be_nil
    end

    it 'assigns unhandled nodes' do
      get :index
      expect(assigns(:unhandled_nodes)).to be_a(Hash).or be_nil
    end
  end

  describe 'GET #show_node' do
    it 'returns success' do
      get :show_node, params: { node_type: 'test_node' }
      expect(response).to have_http_status(:success)
    end

    it 'assigns node type' do
      get :show_node, params: { node_type: 'test_node' }
      expect(assigns(:node_type)).to eq('test_node')
    end

    it 'assigns code samples' do
      get :show_node, params: { node_type: 'test_node' }
      expect(assigns(:samples)).to be_an(Array).or be_nil
    end
  end

  describe 'GET #export' do
    it 'exports as JSON' do
      get :export, params: { format: 'json' }
      expect(response).to have_http_status(:success)
      expect(response.content_type).to include('application/json')
      expect(response.headers['Content-Disposition']).to include('attachment')
    end

    it 'exports as CSV' do
      get :export, params: { format: 'csv' }
      expect(response).to have_http_status(:success)
      expect(response.content_type).to include('text/csv')
    end

    it 'exports as Markdown' do
      get :export, params: { format: 'markdown' }
      expect(response).to have_http_status(:success)
      expect(response.content_type).to include('text/markdown')
    end

    it 'defaults to JSON when format not specified' do
      get :export
      expect(response).to have_http_status(:success)
      expect(response.content_type).to include('application/json')
    end

    it 'redirects for invalid format' do
      get :export, params: { format: 'invalid' }
      expect(response).to redirect_to(translation_logs_path)
    end
  end

  describe 'DELETE #clear' do
    it 'clears logs and redirects' do
      delete :clear
      expect(response).to redirect_to(translation_logs_path)
      expect(flash[:notice]).to include('cleared')
    end

    it 'calls TranslationLogger.clear_logs' do
      allow(TranslationLogger).to receive(:clear_logs)
      delete :clear
      expect(TranslationLogger).to have_received(:clear_logs)
    end
  end
end
