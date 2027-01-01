# frozen_string_literal: true

# Enough of some plots' tiles to build a map's legend when the map fetches its tiles
# later: every tile highlighted for the viewer, plus one available and one other
# unavailable tile.
class LegendTiles
  def initialize(plots:, highlighter:)
    @plots = plots
    @highlighter = highlighter
  end

  def to_a
    highlighted = @highlighter.highlighted_tiles(plot: @plots).to_a
    tiles = Tile.where(plot: @plots)

    highlighted + [tiles.available.first, tiles.unavailable.where.not(id: highlighted).first].compact
  end
end
