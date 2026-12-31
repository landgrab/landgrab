# frozen_string_literal: true

class PlotsController < ApplicationController
  before_action :set_plot, only: %i[show embed map_tiles posts]
  skip_before_action :authenticate_user!, only: %i[show embed map_tiles]
  skip_before_action :store_location, only: %i[embed]

  def show
    log_event_mixpanel('Plots: Show', { authed: user_signed_in?, plot: @plot.hashid, project: @plot.project.hashid })
  end

  def posts; end

  def embed
    render_embed
  end

  # A plot's tiles for a map that fetches them on demand. Colours and borders depend on the
  # viewer, so the response must not be cached.
  def map_tiles
    no_store
    tile_map = TileMap.new(tiles: @plot.tiles_for_map, plot: @plot, highlighter: TileHighlightService.new(viewer: current_user))

    render json: tile_map.to_geojson(map_action: :view_details)
  end

  private

  def set_plot
    @plot = Plot.find_by_hashid!(params[:id])
    scope_to_project(@plot.project)
  end
end
