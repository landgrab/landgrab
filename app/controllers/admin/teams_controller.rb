# frozen_string_literal: true

module Admin
  class TeamsController < BaseController
    before_action :set_team, only: %i[show edit update]

    def index
      @teams = Team.all

      respond_to do |format|
        format.html do
          @teams = @teams.order(id: :desc).page(params[:page])
          render :index
        end
        format.csv do
          @teams = @teams.with_attached_logo
          render_csv('teams')
        end
      end
    end

    def show
      @team_map = TeamMap.new(@team)
    end

    def new
      @team = Team.new
    end

    def edit; end

    def create
      @team = Team.new(team_params)

      if @team.save
        redirect_to admin_team_path(@team), notice: 'Team was successfully created.'
      else
        render :new, status: :unprocessable_content
      end
    end

    def update
      if @team.update(team_params)
        redirect_to admin_team_path(@team), notice: 'Team was successfully updated.'
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    def set_team
      @team = Team.find_by!(slug: params.expect(:id))
    end

    def team_params
      params.expect(
        team: [:title,
               :slug,
               :logo,
               :logo_url,
               :remove_logo,
               :website,
               :description,
               { images: [] }]
      )
    end
  end
end
