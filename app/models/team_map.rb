# frozen_string_literal: true

# What a team's map shows: an overview of the outlines of the plots holding its
# team tiles. Each plot's tiles are fetched by the page only when it drills into
# that plot.
class TeamMap
  attr_reader :team, :team_tiles, :team_plots

  def initialize(team)
    @team = team
    @team_tiles = team.team_tiles.to_a
    @team_plots = team.team_plots.to_a
  end

  delegate :empty?, to: :team_tiles

  def plot_overview
    @plot_overview ||= PlotOverview.new(
      plots: team_plots,
      tile_counts: team_tiles.map(&:plot_id).tally,
      tile_name: 'team tile',
      tiles_url: ->(plot) { Rails.application.routes.url_helpers.map_tiles_plot_path(plot, format: :json, team: team.slug, details: 1) }
    )
  end
end
