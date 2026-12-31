# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Response compression' do
  shared_examples 'a compressible response' do |path|
    it 'is gzipped when the client accepts gzip' do
      get path, headers: { 'Accept-Encoding' => 'gzip' }

      expect(response.headers['Content-Encoding']).to eq('gzip')
      expect(response.headers['Vary']).to match(/accept-encoding/i)
      expect(ActiveSupport::Gzip.decompress(response.body)).to include('</html>')
    end

    it 'is not compressed when the client does not ask for it' do
      get path

      expect(response).to have_http_status(:ok)
      expect(response.headers['Content-Encoding']).to be_nil
      expect(response.body).to include('</html>')
    end
  end

  context 'with a page rendered by the app' do
    it_behaves_like 'a compressible response', '/users/sign_in'
  end

  context 'with a static file from public/' do
    it_behaves_like 'a compressible response', '/404.html'
  end
end
