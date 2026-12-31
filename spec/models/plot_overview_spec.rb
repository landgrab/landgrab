# frozen_string_literal: true

RSpec.describe PlotOverview do
  def square_polygon(offset)
    lng = offset * 0.01
    "POLYGON ((#{lng} 51.5, #{lng + 0.001} 51.5, #{lng + 0.001} 51.501, #{lng} 51.501, #{lng} 51.5))"
  end

  subject(:overview) { described_class.new(plots: [woodland, meadow], tile_counts:, tile_name: 'team tile') }

  let(:meadow) { create(:plot, title: 'Meadow', polygon: square_polygon(0)) }
  let(:woodland) { create(:plot, title: 'Woodland', polygon: square_polygon(1)) }
  let(:tile_counts) { { woodland.id => 2, meadow.id => 1 } }

  describe '#label' do
    it 'names the plot and counts its tiles' do
      expect([overview.label(woodland), overview.label(meadow)])
        .to eq(['Woodland: 2 team tiles', 'Meadow: 1 team tile'])
    end

    it 'counts a plot without a count as having none, and delimits large counts' do
      overview = described_class.new(plots: [woodland, meadow], tile_counts: { woodland.id => 1234 })

      expect([overview.label(woodland), overview.label(meadow)]).to eq(['Woodland: 1,234 tiles', 'Meadow: 0 tiles'])
    end
  end

  describe '#total_text' do
    it 'counts a plot over the count limit at the limit, and says there are more' do
      expect(described_class.new(plots: [woodland, meadow], tile_counts:, count_limit: 1).total_text).to eq('2+')
    end

    it 'totals the tiles across every plot' do
      expect(overview.total_text).to eq('3')
    end
  end

  describe '#to_geojson' do
    let(:features) { JSON.parse(overview.to_geojson) }

    it 'outlines each plot by title, in orange, with its id, label and tile count' do
      expect(features.pluck('properties')).to eq([
                                                   { 'id' => meadow.id, 'title' => 'Meadow', 'label' => 'Meadow: 1 team tile', 'tile_count' => 1, 'colour' => TileMap::ORANGE },
                                                   { 'id' => woodland.id, 'title' => 'Woodland', 'label' => 'Woodland: 2 team tiles', 'tile_count' => 2, 'colour' => TileMap::ORANGE }
                                                 ])
    end

    it 'colours each outline by its tile count when given a colour' do
      overview = described_class.new(plots: [woodland, meadow], tile_counts: { woodland.id => 2 }, colour: ->(count) { count.positive? ? 'green' : 'red' })

      expect(JSON.parse(overview.to_geojson).map { |feature| feature['properties']['colour'] }).to eq(%w[red green])
    end

    it "says where to fetch each plot's tiles from, when given" do
      overview = described_class.new(plots: [woodland, meadow], tile_counts:, tiles_url: ->(plot) { "/tiles/#{plot.id}" })

      expect(JSON.parse(overview.to_geojson).map { |feature| feature['properties']['tiles_url'] })
        .to eq(["/tiles/#{meadow.id}", "/tiles/#{woodland.id}"])
    end

    it 'uses each plot polygon as the outline' do
      expect(features.first).to include('type' => 'Feature')
      expect(features.first['geometry']).to eq(RGeo::GeoJSON.encode(meadow.polygon).as_json)
    end
  end
end
