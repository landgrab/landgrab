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
  # viewer, so the response must not be cached. The other params say what the map is about:
  # team (a team's slug), subject (the user whose profile it is), focus (the tile whose page
  # it is) and details (tiles open a popup rather than their page).
  def map_tiles
    no_store
    tile_map = TileMap.new(tiles: @plot.tiles_for_map, plot: @plot, highlighter: map_highlighter, focus_tiles: map_focus_tiles)

    render json: tile_map.to_geojson(map_action: (:view_details if params[:details].present?))
  end

  private

  def set_plot
    @plot = Plot.find_by_hashid!(params[:id])
    scope_to_project(@plot.project)
  end

  def map_highlighter
    if params[:team].present?
      team = Team.find_from_param(params[:team]) || raise(ActiveRecord::RecordNotFound)
      return TeamTileHighlightService.new(viewer: current_user, team:)
    end

    subject = params[:subject].present? ? User.find_by_hashid!(params[:subject]) : current_user
    TileHighlightService.new(viewer: current_user, subject:)
  end

  def map_focus_tiles
    params[:focus].present? ? [@plot.tiles.find_by_hashid!(params[:focus])] : []
  end
end
