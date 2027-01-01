# frozen_string_literal: true

RSpec.describe LegendTiles do
  subject(:legend_tiles) { described_class.new(plots: [meadow, woodland], highlighter: TileHighlightService.new(viewer:)).to_a }

  let(:viewer) { create(:user) }
  let(:meadow) { create(:plot, title: 'Meadow') }
  let(:woodland) { create(:plot, :elsewhere, title: 'Woodland') }
  let!(:available_tiles) { create_list(:tile, 2, plot: meadow) }
  let!(:taken_tiles) { create_list(:tile, 2, plot: meadow).each { |tile| create(:subscription, tile:) } }
  let!(:own_tiles) { create_list(:tile, 2, plot: woodland).each { |tile| create(:subscription, tile:, redeemer: viewer) } }

  it "holds all the viewer's tiles, one available tile and one other unavailable tile" do
    expect(legend_tiles).to contain_exactly(*own_tiles, available_tiles.first, taken_tiles.first)
  end

  context 'when signed out' do
    let(:viewer) { nil }

    it 'holds one available and one unavailable tile' do
      expect(legend_tiles).to contain_exactly(available_tiles.first, taken_tiles.first)
    end
  end
end
