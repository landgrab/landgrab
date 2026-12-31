# frozen_string_literal: true

# The plot outlines a map opens on before drilling into tiles, each labelled
# with a count of its tiles.
class PlotOverview
  attr_reader :plots

  # plots:       the plots to outline
  # tile_counts: how many tiles to show for each plot, keyed by plot id (e.g. of a team's team tiles)
  # tile_name:   what to call those tiles in each plot's label
  # colour:      outline colour for a plot, given its tile count
  # tiles_url:   when the map isn't given the plots' tiles up front, where to fetch a plot's tiles from
  def initialize(plots:, tile_counts:, tile_name: 'tile', colour: ->(_count) { TileMap::ORANGE }, tiles_url: nil)
    @plots = plots.to_a.sort_by(&:title)
    @tile_counts = tile_counts
    @tile_name = tile_name
    @colour = colour
    @tiles_url = tiles_url
  end

  def tile_count(plot)
    @tile_counts.fetch(plot.id, 0)
  end

  def label(plot)
    "#{plot.title}: #{delimited(tile_count(plot))} #{@tile_name.pluralize(tile_count(plot))}"
  end

  # The tiles across every plot, e.g. "1,234"
  def total_text
    delimited(plots.sum { |plot| tile_count(plot) })
  end

  def to_geojson
    plots.map { |plot| feature(plot) }.to_json
  end

  private

  def delimited(count)
    ActiveSupport::NumberHelper.number_to_delimited(count)
  end

  def feature(plot)
    {
      type: 'Feature',
      geometry: RGeo::GeoJSON.encode(plot.polygon),
      properties: properties(plot)
    }
  end

  def properties(plot)
    count = tile_count(plot)
    properties = { id: plot.id, title: plot.title, label: label(plot), tile_count: count, colour: @colour.call(count) }
    properties[:tiles_url] = @tiles_url.call(plot) if @tiles_url
    properties
  end
end
