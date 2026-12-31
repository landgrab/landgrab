# frozen_string_literal: true

RSpec.describe Admin::TilesController do
  render_views

  let(:admin) { create(:user, admin: true) }

  before do
    sign_in(admin, scope: :user)
    allow(W3wApiService).to receive(:api_key).and_return('test-key')
  end

  describe 'GET new' do
    it 'submits the form to the admin tiles path' do
      get :new

      expect(response.parsed_body.at_css('form')['action']).to eq admin_tiles_path
    end
  end

  describe 'POST create' do
    let(:api_url) { "#{W3wApiService.api_base_url}convert-to-coordinates?words=filled.count.soap" }

    it 'creates the tile with the coordinates from What3Words' do
      square = { southwest: { lng: -0.195543, lat: 51.520833 }, northeast: { lng: -0.195499, lat: 51.52086 } }
      stub_request(:get, api_url).to_return(body: { square: }.to_json)

      expect { post :create, params: { tile: { w3w: 'filled.count.soap' } } }.to change(Tile, :count).by(1)

      expect(response).to redirect_to(admin_tile_path(Tile.reorder(:id).last))
    end

    it 'refuses a second tile for the same address' do
      create(:tile, w3w: 'filled.count.soap')
      stub_request(:get, api_url).to_return(body: { square: { southwest: { lng: 0, lat: 0 }, northeast: { lng: 0, lat: 0 } } }.to_json)

      expect { post :create, params: { tile: { w3w: '///Filled.Count.Soap' } } }.not_to change(Tile, :count)

      expect(response.parsed_body.text).to include('What3Words already has a tile')
    end

    it 'shows the reason on the form when What3Words refuses the address' do
      stub_request(:get, api_url)
        .to_return(status: 400, body: { error: { code: 'BadWords', message: 'words must be a valid 3 word address' } }.to_json)

      expect { post :create, params: { tile: { w3w: 'filled.count.soap' } } }.not_to change(Tile, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('words must be a valid 3 word address')
    end
  end
end
