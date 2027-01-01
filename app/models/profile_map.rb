# frozen_string_literal: true

# What a profile's map shows: an overview of the outlines of the plots holding
# the profile user's own, gifted and referred tiles. Each plot's tiles are
# fetched by the page only when it drills into that plot.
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

  def plot_overview
    @plot_overview ||= PlotOverview.new(
      plots:,
      tile_counts: impact_tiles.map(&:plot_id).tally,
      tiles_url: ->(plot) { Rails.application.routes.url_helpers.map_tiles_plot_path(plot, format: :json, subject: highlighter.subject.hashid) }
    )
  end
end
