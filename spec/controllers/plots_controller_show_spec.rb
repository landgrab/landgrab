# frozen_string_literal: true

RSpec.describe PlotsController do
  render_views

  let(:user) { create(:user) }
  let(:project) { create(:project) }
  let(:plot) { create(:plot) }
  let(:tile) { create(:tile, plot:) }

  describe 'GET plots#show' do
    subject(:do_get) do
      get :show, params: { id: plot.hashid }
    end

    before do
      sign_in(user)
    end

    context 'with a single tile available' do
      before { tile }

      it 'describes it in the singular' do
        do_get

        expect(response.body.squish).to include('There is 1 tile still available to subscribe to')
      end
    end

    context 'when the user has yet to subscribe' do
      before { tile }

      it 'names the colour the map draws available tiles in' do
        do_get

        expect(TileMap::FILLS.fetch(:available)).to eq(TileMap::GREEN)
        expect(response.body.squish).to include('Click an available tile (small green square)')
      end
    end

    context 'when logged out' do
      before do
        sign_out(user)
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows login link' do
        do_get

        expect(response.body).to include(new_user_session_path)
      end

      it 'shows the plot details anyway' do
        do_get

        expect(response.body).to include(plot.title)
      end
    end

    context 'when not subscribed to a tile' do
      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows the plot details' do
        do_get

        expect(response.body).to include(plot.title)
      end

      it 'shows option to subscribe to the plot' do
        tile
        do_get

        expect(response.body).to match(/Click an available tile .+ to subscribe/)
      end
    end

    context 'when every tile in the plot is taken' do
      before { create(:subscription, tile:, subscriber: create(:user)) }

      it 'does not ask for a tile to be chosen' do
        do_get

        expect(response.body.squish).to include('There are 0 tiles still available')
        expect(response.body).not_to include('Click an available tile')
      end

      it 'links to the project when it has other plots' do
        create(:plot, :elsewhere, project: plot.project)

        do_get

        expect(response.body).to include("See the other plots in #{plot.project.title}")
      end

      it 'does not ask a visitor to log in to subscribe' do
        sign_out(user)

        do_get

        expect(response.body).not_to include('to subscribe to a tile in this plot')
      end
    end

    context 'when subscribed to tile in current plot' do
      let(:subscription) { create(:subscription, subscriber: user, tile:) }

      before do
        subscription
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'mentions the tile' do
        do_get

        expect(response.body).to include(tile.w3w)
      end

      it 'shows a message that you are subscribed' do
        do_get

        expect(response.body).to include('already subscribed to a tile in this plot')
      end
    end
  end

  describe 'the image used when a plot page is shared' do
    let(:og_image) { response.parsed_body.at_css('meta[property="og:image"]')&.[]('content') }

    before { sign_in(user) }

    it 'is the image of the plot' do
      plot.update!(hero_image_url: 'https://images.example.com/plot.jpg')

      get :show, params: { id: plot.hashid }

      expect(og_image).to eq('https://images.example.com/plot.jpg')
    end

    it 'falls back to the image of its project' do
      plot.project.update!(hero_image_url: 'https://images.example.com/project.jpg')

      get :show, params: { id: plot.hashid }

      expect(og_image).to eq('https://images.example.com/project.jpg')
    end

    it 'is not a placeholder' do
      get :show, params: { id: plot.hashid }

      expect(og_image).to be_nil
    end
  end

  describe 'GET plots#embed' do
    before { tile }

    it 'does not become the page to return to after logging in' do
      sign_out(user)

      get :embed, params: { id: plot.hashid }

      expect(session[:user_return_to]).to be_nil
    end

    it 'hides the legend by default' do
      get :embed, params: { id: plot.hashid }

      expect(response.body).to include('data-tiles=')
      expect(response.body).not_to include('tile-legend')
    end

    it 'shows the legend in a banner with legend=1' do
      get :embed, params: { id: plot.hashid, legend: '1' }

      expect(response.parsed_body.at_css('.map-legend-banner .tile-legend')).to be_present
    end

    it 'hides the legend with legend=0' do
      get :embed, params: { id: plot.hashid, legend: '0' }

      expect(response.body).not_to include('tile-legend')
    end

    # Following a tile inside the frame shows nothing, as the tile page refuses to be framed on another site
    it 'opens a popup linking out of the frame when a tile is clicked' do
      get :embed, params: { id: plot.hashid }

      tiles = JSON.parse(response.parsed_body.at_css('[data-tiles]')['data-tiles'])
      expect(tiles.sole.dig('properties', 'popupContent')).to include(tile_path(tile), 'target="_top"')
    end
  end
end
