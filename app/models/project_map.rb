# frozen_string_literal: true

# What a project page's map shows: an overview of the project's plot outlines,
# coloured and labelled by how many available tiles each has. Each plot's tiles
# are fetched by the page only when it drills into that plot. Also totals the
# project's tiles.
class ProjectMap
  # Visitors aren't told exactly how many tiles are available beyond this many in a plot
  AVAILABLE_COUNT_LIMIT = 100

  attr_reader :project, :plots

  def initialize(project)
    @project = project
    @plots = project.plots.where(id: Tile.select(:plot_id)).to_a
  end

  delegate :empty?, to: :plots

  def plot_overview
    @plot_overview ||= PlotOverview.new(
      plots:,
      tile_counts: plots.to_h { |plot| [plot.id, counts.available(plot)] },
      tile_name: 'available tile',
      count_limit: AVAILABLE_COUNT_LIMIT,
      colour: ->(count) { count.positive? ? TileMap::GREEN : TileMap::RED },
      tiles_url: ->(plot) { Rails.application.routes.url_helpers.map_tiles_plot_path(plot, format: :json) }
    )
  end

  def tile_count
    @tile_count ||= plots.sum { |plot| counts.total(plot) }
  end

  # Enough of the project's tiles to build the map's legend before any are fetched: every
  # tile highlighted for the viewer, plus one available and one other unavailable tile
  def legend_tiles(highlighter)
    highlighted = highlighter.highlighted_tiles(plot: plots).to_a
    tiles = Tile.where(plot: plots)

    highlighted + [tiles.available.first, tiles.unavailable.where.not(id: highlighted).first].compact
  end

  private

  def counts
    @counts ||= PlotTileCounts.new(plots)
  end
end
