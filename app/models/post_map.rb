# frozen_string_literal: true

# What a post's map shows: the tiles the post mentions or is associated with.
# When they're in several plots it opens on an overview of those plots'
# outlines, each labelled with how many of the post's tiles it contains.
class PostMap
  attr_reader :post, :tiles

  def initialize(post)
    @post = post
    @tiles = (post.associated_tiles.to_a + post.mentioned_tiles.to_a).uniq
  end

  # The associated plot to zoom to, so long as no tile would be left off screen
  def plot
    plot = post.associated_plots.first
    plot if plot && tiles.all? { |tile| tile.plot_id == plot.id }
  end

  # Nil unless there are several plots to choose between. A tile without a plot
  # would be in none of the outlines, so then the map shows the tiles directly.
  def plot_overview
    plot_ids = tiles.map(&:plot_id).uniq
    return if plot_ids.size < 2 || plot_ids.include?(nil)

    PlotOverview.new(plots: Plot.where(id: plot_ids), tile_counts: tiles.map(&:plot_id).tally)
  end
end
