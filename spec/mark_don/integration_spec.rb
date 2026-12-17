require 'rails_helper'

RSpec.describe 'Markdown format', type: :request do
  describe 'format.markdown in respond_to (per-action)' do
    it 'returns markdown when Accept: text/markdown' do
      get '/rooms/1', headers: { 'Accept' => 'text/markdown' }

      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include('text/markdown')
      expect(response.body).to include('# Room 1')
      expect(response.body).to include('**great**')
      expect(response.body).to include('[nice view](/view)')
      expect(response.body).to include('WiFi included')
    end

    it 'returns html for a normal request' do
      get '/rooms/1'

      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include('text/html')
      expect(response.body).to include('<h1>')
    end

    it 'returns markdown when using .markdown format suffix' do
      get '/rooms/1.markdown'

      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include('text/markdown')
      expect(response.body).to include('# Room 1')
    end
  end

  describe 'responses that are not HTML' do
    it 'leaves a file untouched when the client accepts markdown' do
      get '/rooms/1/photo', headers: { 'Accept' => 'text/markdown' }

      expect(response.content_type).to eq('image/png')
      expect(response.body.b).to eq("\x89PNG\r\n".b)
    end
  end

  describe 'Vary header' do
    let(:browser) { 'text/html,application/xhtml+xml,*/*;q=0.8' }

    it 'varies on Accept for both representations of a page' do
      ['/rooms/1', '/articles/42'].each do |path|
        [browser, 'text/markdown'].each do |accept|
          get path, headers: { 'Accept' => accept }

          expect(response.headers['Vary'].to_s.split(', ')).to include('Accept'), "#{path} #{accept}"
        end
      end
    end

    it 'does not add it to a file' do
      get '/rooms/1/photo', headers: { 'Accept' => browser }

      expect(response.headers['Vary'].to_s).not_to include('Accept')
    end
  end

  describe 'markdown_render macro (controller-level)' do
    it 'returns markdown without format.markdown in respond_to' do
      get '/articles/42', headers: { 'Accept' => 'text/markdown' }

      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include('text/markdown')
      expect(response.body).to include('# Article 42')
      expect(response.body).to include('_interesting_')
    end

    it 'returns html when not requesting markdown' do
      get '/articles/42'

      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include('text/html')
      expect(response.body).to include('<h1>')
    end
  end
end
