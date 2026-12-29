# frozen_string_literal: true

RSpec.describe StaticPagesController do
  render_views

  describe 'GET support' do
    it 'does not skip a heading level' do
      get :support

      expect(response.parsed_body.css('.container-xl h1, .container-xl h2, .container-xl h3').map(&:name)).to eq %w[h1 h2]
    end
  end
end
