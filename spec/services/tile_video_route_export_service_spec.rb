# frozen_string_literal: true

RSpec.describe TileVideoRouteExportService do
  def grid_tile(column)
    west = -0.001 + (column * 0.00004)
    create(:tile, w3w: "col#{('a'.ord + column).chr}.tile.name", southwest: "POINT(#{west} 51.5)", northeast: "POINT(#{west + 0.00004} 51.50003)")
  end

  def entries(zip_data)
    Zip::InputStream.open(StringIO.new(zip_data)) do |zip|
      entries = {}
      while (entry = zip.get_next_entry)
        entries[entry.name] = zip.read
      end
      entries
    end
  end

  it 'returns nothing when there are no tiles' do
    expect(described_class.call([])).to be_nil
  end

  it 'zips a KMZ route for the part, and a manifest' do
    expect(entries(described_class.call([grid_tile(0)])).keys).to eq %w[part-1-of-1.kmz manifest.csv]
  end

  it 'zips one KMZ per part, named with the number of parts' do
    stub_const('TileVideoRoutePlanner::TILES_PER_PART', 1)

    names = entries(described_class.call([grid_tile(0), grid_tile(1)])).keys

    expect(names).to eq %w[part-1-of-2.kmz part-2-of-2.kmz manifest.csv]
  end

  describe 'the manifest' do
    let(:rows) { CSV.parse(entries(described_class.call([grid_tile(1), grid_tile(0), grid_tile(2)])).fetch('manifest.csv'), headers: true) }

    it 'lists every clip in the order it is filmed, with its tile and whether to reverse it' do
      expect(rows.map { |row| row.to_h.slice('part', 'order', 'what3words', 'direction', 'reverse') }).to eq [
        { 'part' => '1', 'order' => '1', 'what3words' => 'cola.tile.name', 'direction' => 'descent', 'reverse' => 'yes' },
        { 'part' => '1', 'order' => '2', 'what3words' => 'colb.tile.name', 'direction' => 'climb', 'reverse' => 'no' },
        { 'part' => '1', 'order' => '3', 'what3words' => 'colc.tile.name', 'direction' => 'descent', 'reverse' => 'yes' }
      ]
    end

    it 'gives each clip the coordinates of its tile centre' do
      expect(Float(rows.first['latitude'])).to be_within(1e-9).of(51.500015)
      expect(Float(rows.first['longitude'])).to be_within(1e-9).of(-0.00098)
    end
  end
end
