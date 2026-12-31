# frozen_string_literal: true

# What a profile's map shows: an overview of the plots holding the profile
# user's own, gifted and referred tiles, drilling into those tiles plus a sample
# of each plot's other tiles for context.
class ProfileMap
  attr_reader :impact_tiles, :highlighter, :plots

  # impact_tiles: the profile user's tiles, counted in each plot's label
  # highlighter:  a TileHighlightService for the viewer, with the profile user as subject
  def initialize(impact_tiles:, highlighter:)
    @impact_tiles = impact_tiles.to_a
    @highlighter = highlighter
    @plots = @impact_tiles.map(&:plot).uniq
  end

  delegate :empty?, to: :impact_tiles

  # Highlighted tiles are fetched separately, as the sample may leave them out
  def tiles
    @tiles ||= highlighter.highlighted_tiles(plot: plots).to_a + plots.flat_map(&:tiles_for_map)
  end

  def plot_overview
    @plot_overview ||= PlotOverview.new(plots:, tile_counts: impact_tiles.map(&:plot_id).tally)
  end
end
