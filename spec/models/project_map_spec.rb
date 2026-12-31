# frozen_string_literal: true

RSpec.describe ProjectMap do
  def square_polygon(offset)
    lng = offset * 0.01
    "POLYGON ((#{lng} 51.5, #{lng + 0.001} 51.5, #{lng + 0.001} 51.501, #{lng} 51.501, #{lng} 51.5))"
  end

  subject(:project_map) { described_class.new(project) }

  let(:project) { create(:project) }
  let(:meadow) { create(:plot, project:, title: 'Meadow', polygon: square_polygon(0)) }
  let(:woodland) { create(:plot, project:, title: 'Woodland', polygon: square_polygon(1)) }

  context 'when the project has no tiles' do
    before { create(:plot, project:) }

    it { is_expected.to be_empty }
  end

  context 'when the project has plots with tiles' do
    before do
      create_list(:tile, 2, plot: meadow)
      create(:subscription, tile: create(:tile, plot: meadow))
      create(:subscription, tile: create(:tile, plot: woodland))
      create(:plot, project:, title: 'Unpopulated', polygon: square_polygon(2))
      create(:tile, plot: create(:plot, title: 'Other project', polygon: square_polygon(3)))
    end

    it 'includes only the project plots that have tiles' do
      expect(project_map.plots).to contain_exactly(meadow, woodland)
    end

    it 'totals the tiles and available tiles' do
      expect([project_map.tile_count, project_map.plot_overview.total_text]).to eq([4, '2'])
    end

    it "says where to fetch each plot's tiles from" do
      urls = JSON.parse(project_map.plot_overview.to_geojson).map { |feature| feature['properties']['tiles_url'] }

      expect(urls).to eq(["/plots/#{meadow.hashid}/map_tiles.json", "/plots/#{woodland.hashid}/map_tiles.json"])
    end

    it 'labels each plot outline with its available tiles, green with some and red with none' do
      properties = JSON.parse(project_map.plot_overview.to_geojson).pluck('properties')

      expect(properties.map { |p| p.values_at('label', 'colour') })
        .to eq([['Meadow: 2 available tiles', TileMap::GREEN], ['Woodland: 0 available tiles', TileMap::RED]])
    end
  end

  context 'when a plot has more available tiles than are counted out' do
    before do
      stub_const('ProjectMap::AVAILABLE_COUNT_LIMIT', 2)
      create_list(:tile, 4, plot: meadow)
      create_list(:tile, 2, plot: woodland)
    end

    it 'labels it "2+", and the others exactly' do
      labels = JSON.parse(project_map.plot_overview.to_geojson).map { |feature| feature['properties']['label'] }

      expect(labels).to eq(['Meadow: 2+ available tiles', 'Woodland: 2 available tiles'])
    end

    it 'totals the available tiles as "4+"' do
      expect(project_map.plot_overview.total_text).to eq('4+')
    end

    it 'does not tell the page the exact count' do
      counts = JSON.parse(project_map.plot_overview.to_geojson).map { |feature| feature['properties']['tile_count'] }

      expect(counts).to eq([2, 2])
    end
  end

  describe '#legend_tiles' do
    subject(:legend_tiles) { project_map.legend_tiles(TileHighlightService.new(viewer:)) }

    let(:viewer) { create(:user) }
    let!(:available_tiles) { create_list(:tile, 2, plot: meadow) }
    let!(:taken_tiles) { create_list(:tile, 2, plot: meadow).each { |tile| create(:subscription, tile:) } }
    let!(:own_tiles) { create_list(:tile, 2, plot: woodland).each { |tile| create(:subscription, tile:, redeemer: viewer) } }

    it "holds all the viewer's tiles, one available tile and one other unavailable tile" do
      expect(legend_tiles).to contain_exactly(*own_tiles, available_tiles.first, taken_tiles.first)
    end

    context 'when logged out' do
      let(:viewer) { nil }

      it 'holds one available and one unavailable tile' do
        expect(legend_tiles).to contain_exactly(available_tiles.first, taken_tiles.first)
      end
    end
  end
end
