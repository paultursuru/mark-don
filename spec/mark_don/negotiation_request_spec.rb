require 'rails_helper'

RSpec.describe 'Accept negotiation', type: :request do
  def fetch(path, accept)
    get path, headers: { 'Accept' => accept }
  end

  def expect_representation(type)
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq(type)
    expect(response.headers['Vary'].to_s.split(', ')).to include('Accept')
    expect(response.body).to include(type == 'text/html' ? '<h1>' : '# ')
  end

  pages = %w[/presentation /presentation/implicit /presentation/html_only /presentation/data /rooms/1 /articles/42]

  pages.each do |path|
    describe path do
      ['text/markdown', 'text/markdown, */*', 'text/html, text/markdown'].each do |accept|
        it "serves Markdown for #{accept}" do
          fetch path, accept
          expect_representation 'text/markdown'
        end
      end

      ['text/html, text/markdown;q=0.5', 'text/markdown;q=0, */*', 'text/markdown;q=0', '*/*', 'text/*', ''].each do |accept|
        it "serves HTML for #{accept.inspect}" do
          fetch path, accept
          expect(request.env['HTTP_ACCEPT']).to eq(accept)
          expect_representation 'text/html'
        end
      end

      it 'never fails with a 5xx when neither representation is acceptable' do
        ['image/png', 'application/pdf', 'foo/bar', 'garbage', 'text/html;q=0'].each do |accept|
          fetch path, accept
          expect(response.status).to be_in([200, 406]), "#{accept}: #{response.status}"
        end
      end
    end
  end

  it 'falls back to HTML where an explicit render would miss a template' do
    fetch '/presentation', 'image/png'
    expect_representation 'text/html'
  end

  it 'keeps the 406 of a respond_to block that offers nothing acceptable' do
    fetch '/presentation/html_only', 'image/png'
    expect(response).to have_http_status(:not_acceptable)
  end

  describe 'an explicit extension' do
    it 'wins over Accept' do
      fetch '/rooms/1.md', 'text/html'
      expect_representation 'text/markdown'

      fetch '/rooms/1.html', 'text/markdown'
      expect_representation 'text/html'
    end
  end

  describe 'other extensions' do
    pages.grep_v('/articles/42').each do |path|
      it "never fails with a 5xx nor refuses .txt on #{path}" do
        %w[png json].each do |extension|
          fetch "#{path}.#{extension}", '*/*'
          expect(response.status).to be_in([200, 406]), "#{extension}: #{response.status}"
        end

        ['*/*', 'text/plain', 'text/markdown'].each do |accept|
          fetch "#{path}.txt", accept
          expect_representation 'text/html'
        end

        fetch "#{path}.md", 'image/png'
        expect_representation 'text/markdown'
      end
    end

    it 'keeps serving JSON by extension' do
      fetch '/presentation/data.json', 'text/markdown'
      expect(response.media_type).to eq('application/json')
    end
  end

  it 'leaves an unreadable body to the action' do
    post '/presentation/webhook', params: '{oops', headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response).to have_http_status(:ok)
    expect(response.body).to eq('{oops')
  end

  describe 'other formats' do
    it 'serves JSON to a client asking for it' do
      fetch '/presentation/data', 'application/json'
      expect(response.media_type).to eq('application/json')
      expect(response.parsed_body).to eq('name' => 'mark-don')
    end

    it 'keeps JSON when the client prefers it to Markdown' do
      fetch '/presentation/data', 'application/json, text/markdown;q=0.5'
      expect(response.media_type).to eq('application/json')
    end

    it 'leaves a file untouched when the client asks for its type' do
      ['image/png', 'image/png, text/markdown;q=0.5'].each do |accept|
        fetch '/rooms/1/photo', accept
        expect(response.media_type).to eq('image/png')
        expect(response.body.b).to eq("\x89PNG\r\n".b)
      end
    end
  end

  it 'ignores the User-Agent' do
    get '/rooms/1', headers: { 'Accept' => '*/*', 'User-Agent' => 'ClaudeBot/1.0' }
    expect_representation 'text/html'
  end

  it 'respects ignore_accept_header' do
    allow(ActionDispatch::Request).to receive(:ignore_accept_header).and_return(true)
    fetch '/rooms/1', 'text/markdown'
    expect(response.media_type).to eq('text/html')
  end
end
