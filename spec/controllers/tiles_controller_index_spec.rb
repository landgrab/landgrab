# frozen_string_literal: true

RSpec.describe TilesController do
  render_views

  describe 'GET tiles#index' do
    let(:plot) { create(:plot) }
    let!(:tile) { create(:tile, plot:) }

    it 'lists all tiles' do
      get :index

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(tile.w3w)
    end

    it 'names each row\'s links after its tile' do
      get :index

      link_texts = response.parsed_body.css('tbody a').map { |link| link.text.squish }
      expect(link_texts).to include("Details of #{tile.w3w}", "View on What3Words (#{tile.w3w})")
    end

    it 'lists the newest tiles first' do
      newer_tile = create(:tile, plot:)

      get :index

      expect(response.body.index(newer_tile.w3w)).to be < response.body.index(tile.w3w)
    end

    it 'lists only the tiles in the given plot' do
      other_tile = create(:tile)

      get :index, params: { plot: plot.hashid }

      expect(response.body).to include(tile.w3w)
      expect(response.body).not_to include(other_tile.w3w)
    end

    it 'draws no table of headings for a plot without tiles' do
      get :index, params: { plot: create(:plot, :elsewhere).hashid }

      expect(response.parsed_body.at_css('table')).to be_nil
    end

    it 'draws no map for a plot without tiles' do
      get :index, params: { plot: create(:plot, polygon: 'POLYGON ((1 51.5, 1.001 51.5, 1.001 51.501, 1 51.501, 1 51.5))').hashid }

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include('data-tiles=')
    end
  end
end
