# frozen_string_literal: true

class UsersController < ApplicationController
  skip_before_action :authenticate_user!, only: :profile

  def me
    return redirect_to user_profile_path(current_user.username) if current_user.username.present?

    @profile_user = current_user
    load_impact
  end

  def profile
    @profile_user = User.find_from_param(params.expect(:username)) || raise(ActiveRecord::RecordNotFound)
    load_impact
  end

  private

  # Counts and maps the profile user's own, gifted and referred tiles
  def load_impact
    highlighter = TileHighlightService.new(viewer: @profile_user)
    tiles = highlighter.highlighted_tiles.includes(:plot, :latest_subscription).select(&:plot)

    @impact_counts = tiles.map { |tile| highlighter.category_for(tile) }.tally
    @profile_map = ProfileMap.new(
      impact_tiles: tiles,
      highlighter: TileHighlightService.new(viewer: current_user, subject: @profile_user)
    )
  end
end
