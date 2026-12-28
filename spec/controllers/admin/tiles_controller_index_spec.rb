# frozen_string_literal: true

RSpec.describe Admin::TilesController do
  render_views

  before do
    sign_in(create(:user, admin: true), scope: :user)
    Tile.delete_all
  end

  describe 'GET index searching by w3w address' do
    let!(:match) { create(:tile, w3w: 'filled.count.soap') }
    let!(:other) { create(:tile, w3w: 'apple.mango.plum') }

    it 'finds the tile from a full address pasted with slashes, capitals and spaces' do
      get :index, params: { w3w: ' ///Filled.Count.Soap ' }

      expect(response.body).to include(admin_tile_path(match))
      expect(response.body).not_to include(admin_tile_path(other))
    end
  end

  describe 'GET index with none' do
    it_behaves_like 'an admin index with a single empty state', 'No tiles found'

    it 'does not render an empty table' do
      get(:index)

      expect(response.body).not_to include('<table')
    end
  end

  describe 'GET index map' do
    it 'is drawn when there are tiles' do
      create(:tile)

      get :index

      expect(response.body).to include('data-tiles')
    end

    it 'is left out when no tiles match' do
      get :index

      expect(response.body).not_to include('data-tiles')
    end
  end
end
