# frozen_string_literal: true

class ProjectsController < ApplicationController
  include ProjectScoped

  before_action :set_project, only: %i[show explore welcome find_tile posts]
  skip_before_action :authenticate_user!, only: %i[index show explore find_tile]

  def index
    log_event_mixpanel('Projects: Index', { authed: user_signed_in? })
    @projects = Project.where(public: true).with_attached_hero_image.order(id: :desc).page(params[:page])
  end

  def show
    @project_map = ProjectMap.new(@project)
    log_event_mixpanel('Projects: Show', { authed: user_signed_in?, project: @project.hashid })
  end

  def posts; end

  def explore
    log_event_mixpanel('Projects: Explore', { authed: user_signed_in?, project: @project.hashid })
    @plot = @project.plots.with_available_tiles.sample

    return redirect_to project_path(@project), flash: { danger: 'There are no available tiles to explore in this project' } if @plot.nil?

    @available_limit = 200
    @available_tiles = @plot.tiles.available.includes(:latest_subscription).sample(@available_limit)
    @unavailable_tiles = @plot.tiles.unavailable.includes(:latest_subscription).distinct.sample(250 - @available_tiles.size)
  end

  def welcome
    log_event_mixpanel('Projects: Welcome', { authed: user_signed_in?, project: @project.hashid })
  end

  def find_tile
    @tiles = Tile.where(plot: @project.plots).includes(:latest_subscription)
    log_event_mixpanel('Projects: Find Tile', { authed: user_signed_in?, project: @project.hashid })
  end

  private

  def set_project
    set_current_project
    @project = current_project
  end
end
