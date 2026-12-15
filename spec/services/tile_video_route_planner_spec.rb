# frozen_string_literal: true

RSpec.describe TileVideoRoutePlanner do
  let(:latitude) { 51.5 }
  let(:metres_per_degree_latitude) { 111_320.0 }
  let(:tile_size_degrees_lat) { 3 / metres_per_degree_latitude }
  let(:tile_size_degrees_lng) { 3 / (metres_per_degree_latitude * Math.cos(latitude * Math::PI / 180)) }

  # A tile on the 3 m grid; row 0 is the northernmost row, column 0 the westernmost column
  # What3Words addresses only allow letters, so rows and columns are lettered a, b, c...
  def w3w_for(row, column)
    "row#{('a'.ord + row).chr}.col#{('a'.ord + column).chr}.tile"
  end

  def grid_tile(row, column, w3w: w3w_for(row, column))
    west = -0.001 + (column * tile_size_degrees_lng)
    south = latitude - (row * tile_size_degrees_lat)
    create(:tile, w3w:,
                  southwest: "POINT(#{west} #{south})",
                  northeast: "POINT(#{west + tile_size_degrees_lng} #{south + tile_size_degrees_lat})")
  end

  def route_order(parts)
    parts.flat_map { |part| part.clips.map { |clip| clip.tile.w3w } }
  end

  describe '.call' do
    it 'plans nothing for no tiles' do
      expect(described_class.call([])).to eq []
    end

    it 'starts in the north-west, sweeping west to east then east to west on each row south' do
      tiles = [grid_tile(1, 0), grid_tile(0, 1), grid_tile(1, 1), grid_tile(0, 0), grid_tile(2, 0), grid_tile(2, 1)]

      order = route_order(described_class.call(tiles))

      expect(order).to eq([[0, 0], [0, 1], [1, 1], [1, 0], [2, 0], [2, 1]].map { |row, column| w3w_for(row, column) })
    end

    it 'films a descent on arrival at height, then climbs and descends alternately between close tiles' do
      tiles = [grid_tile(0, 0), grid_tile(0, 1), grid_tile(0, 2)]

      clips = described_class.call(tiles).first.clips

      expect(clips.map(&:direction)).to eq %i[descent climb descent]
    end

    it 'flags only descents to be reversed' do
      clips = described_class.call([grid_tile(0, 0), grid_tile(0, 1)]).first.clips

      expect(clips.map(&:reverse?)).to eq [true, false]
    end

    it 'flies low between close tiles, going straight from the bottom of one clip to the bottom of the next' do
      waypoints = described_class.call([grid_tile(0, 0), grid_tile(0, 1)]).first.waypoints

      expect(waypoints.map(&:height)).to eq [20, 2, 2, 20]
    end

    it 'crosses at 20 m between tiles further apart than 15 m, then films a descent' do
      far = grid_tile(0, 10) # 30 m away
      tiles = [grid_tile(0, 0), far]

      part = described_class.call(tiles).first

      expect(part.waypoints.map(&:height)).to eq [20, 2, 20, 20, 2]
      expect(part.clips.map(&:direction)).to eq %i[descent descent]
    end

    it 'climbs straight up from the bottom of a clip when the next tile is far, in the same place' do
      waypoints = described_class.call([grid_tile(0, 0), grid_tile(0, 10)]).first.waypoints

      expect(waypoints[2]).to have_attributes(longitude: waypoints[1].longitude, latitude: waypoints[1].latitude, height: 20)
    end

    it 'starts and stops recording at the two ends of each clip, above the tile centre' do
      tile = grid_tile(0, 0)

      start, stop = described_class.call([tile]).first.waypoints

      expect([start.action, stop.action]).to eq %i[start_record stop_record]
      expect([start.longitude, start.latitude]).to eq [stop.longitude, stop.latitude]
      expect(start.longitude).to be_within(1e-9).of((tile.southwest.x + tile.northeast.x) / 2)
    end

    it 'films at 2 m per second, crossing at 2 m per second when low but faster when high' do
      waypoints = described_class.call([grid_tile(0, 0), grid_tile(0, 1), grid_tile(0, 2)]).first.waypoints

      expect(waypoints.map(&:speed)).to eq [2, 2, 2, 5, 2, 5]
    end

    context 'with more tiles than fit in one part' do
      before { stub_const("#{described_class}::TILES_PER_PART", 2) }

      let(:parts) { described_class.call([grid_tile(0, 0), grid_tile(0, 1), grid_tile(0, 2)]) }

      it 'splits them into numbered parts in sweep order' do
        expect(parts.map(&:number)).to eq [1, 2]
        expect(parts.map { |part| part.clips.size }).to eq [2, 1]
      end

      it 'starts every part high, as if arriving from takeoff' do
        expect(parts.map { |part| part.clips.first.direction }).to eq %i[descent descent]
      end
    end
  end
end
