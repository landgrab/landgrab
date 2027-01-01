# frozen_string_literal: true

RSpec.describe 'Map tiles fetched on demand' do
  include Devise::Test::IntegrationHelpers

  let(:project) { create(:project) }
  let(:plot) { create(:plot, project:) }
  let(:viewer) { create(:user) }
  let!(:available_tile) { create(:tile, plot:) }
  let!(:own_tile) { create(:tile, plot:).tap { |tile| create(:subscription, tile:, redeemer: viewer) } }
  let!(:gifted_tile) { create(:tile, plot:).tap { |tile| create(:subscription, tile:, subscriber: viewer, redeemer: create(:user)) } }
  let!(:referred_tile) do
    referee = create(:user, referrer: viewer)
    create(:tile, plot:).tap { |tile| create(:subscription, tile:, subscriber: referee, redeemer: referee) }
  end

  def fetched_properties
    response.parsed_body.to_h { |feature| [feature['properties']['w3w'], feature['properties']] }
  end

  describe 'the project page' do
    it 'sends no tiles, only where to fetch them for each plot' do
      get project_path(project)

      map = response.parsed_body.at_css('[data-plots]')
      expect(JSON.parse(map['data-tiles'])).to eq([])
      expect(JSON.parse(map['data-plots']).map { |feature| feature['properties']['tiles_url'] })
        .to eq([map_tiles_plot_path(plot, format: :json, details: 1)])
    end

    it "includes the viewer's own, gifted and referred tiles in the legend" do
      sign_in viewer

      get project_path(project)

      expect(response.parsed_body.css('.list-inline-item').map { |item| item.text.squish })
        .to eq(['My tile', 'My gifted tile', 'My referred tile', 'Available'])
    end

    it 'shows signed out visitors only whether tiles are available' do
      get project_path(project)

      expect(response.parsed_body.css('.list-inline-item').map { |item| item.text.squish }).to eq(%w[Available Unavailable])
    end
  end

  describe "a plot's tiles" do
    it 'are public, coloured by availability and linked to their pages' do
      get map_tiles_plot_path(plot, format: :json, details: 1)

      expect(fetched_properties.transform_values { |properties| properties['colour'] })
        .to eq(available_tile.w3w => TileMap::GREEN, own_tile.w3w => TileMap::RED,
               gifted_tile.w3w => TileMap::RED, referred_tile.w3w => TileMap::RED)
      expect(fetched_properties.dig(available_tile.w3w, 'popupContent')).to include(tile_path(available_tile))
    end

    it "are coloured for the viewer's own, gifted and referred tiles" do
      sign_in viewer

      get map_tiles_plot_path(plot, format: :json)

      expect(fetched_properties.transform_values { |properties| properties['colour'] })
        .to eq(available_tile.w3w => TileMap::GREEN, own_tile.w3w => TileMap::ORANGE,
               gifted_tile.w3w => TileMap::LIME, referred_tile.w3w => TileMap::BLUE)
    end

    it "always include the viewer's tiles, even when the sample would leave them out" do
      stub_const('Plot::MAP_TILE_LIMIT', 0)
      stub_const('Plot::MAP_UNAVAILABLE_TILE_LIMIT', 0)
      sign_in viewer

      get map_tiles_plot_path(plot, format: :json)

      expect(fetched_properties.keys).to contain_exactly(own_tile.w3w, gifted_tile.w3w, referred_tile.w3w)
    end

    it 'must not be cached' do
      get map_tiles_plot_path(plot, format: :json)

      expect(response.headers['Cache-Control']).to eq('no-store')
    end

    it 'are not found for an unknown plot' do
      get '/plots/nosuchplot/map_tiles.json'

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'what else the map is about' do
    let(:team) { create(:team) }

    def colour_of(tile)
      fetched_properties.dig(tile.w3w, 'colour')
    end

    it 'has no popups unless asked for' do
      get map_tiles_plot_path(plot, format: :json)

      expect(fetched_properties.dig(available_tile.w3w, 'popupContent')).to be_nil
    end

    it "colours a team's tiles" do
      viewer.update!(team:)

      get map_tiles_plot_path(plot, format: :json, team: team.slug)

      expect([colour_of(own_tile), colour_of(gifted_tile)]).to eq([TileMap::ORANGE, TileMap::RED])
    end

    it "colours the tiles of the profile's user" do
      get map_tiles_plot_path(plot, format: :json, subject: viewer.hashid)

      expect([colour_of(own_tile), colour_of(gifted_tile), colour_of(referred_tile)]).to eq([TileMap::ORANGE, TileMap::LIME, TileMap::BLUE])
    end

    it "outlines a tile page's own tile in white, even when the sample would leave it out" do
      stub_const('Plot::MAP_TILE_LIMIT', 0)
      stub_const('Plot::MAP_UNAVAILABLE_TILE_LIMIT', 0)

      get map_tiles_plot_path(plot, format: :json, focus: available_tile.hashid)

      expect(fetched_properties.dig(available_tile.w3w, 'border')).to eq(TileMap::WHITE)
    end

    it 'is not found for an unknown team' do
      get map_tiles_plot_path(plot, format: :json, team: 'no-such-team')

      expect(response).to have_http_status(:not_found)
    end

    it "is not found for another plot's tile" do
      other_tile = create(:tile, plot: create(:plot, :elsewhere))

      get map_tiles_plot_path(plot, format: :json, focus: other_tile.hashid)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'the pages that fetch them' do
    let(:team) { create(:team) }

    def tiles_sent
      JSON.parse(response.parsed_body.at_css('[data-tiles]')['data-tiles']).map { |feature| feature['properties']['w3w'] }
    end

    def outline_urls
      JSON.parse(response.parsed_body.at_css('[data-plots]')['data-plots']).map { |feature| feature['properties']['tiles_url'] }
    end

    it 'sends no tiles with a plot page' do
      sign_in viewer

      get plot_path(plot)

      expect(tiles_sent).to eq([])
      expect(response.body).to include(map_tiles_plot_path(plot, format: :json))
    end

    it 'sends only its own tile with a tile page' do
      get tile_path(available_tile)

      expect(tiles_sent).to eq([available_tile.w3w])
    end

    it "sends no tiles with a team page, and asks for the team's colours" do
      viewer.update!(team:)

      get team_path(team)

      expect(tiles_sent).to eq([])
      expect(outline_urls).to eq([map_tiles_plot_path(plot, format: :json, team: team.slug, details: 1)])
    end

    it "sends no tiles with a profile, and asks for its user's colours" do
      viewer.update!(username: 'freya')

      get user_profile_path('freya')

      expect(tiles_sent).to eq([])
      expect(outline_urls).to eq([map_tiles_plot_path(plot, format: :json, subject: viewer.hashid)])
    end
  end
end
