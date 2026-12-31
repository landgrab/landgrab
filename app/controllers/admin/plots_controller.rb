# frozen_string_literal: true

module Admin
  class PlotsController < BaseController
    before_action :set_plot, only: %i[show edit update flight_area tile_video_route]

    def index
      @project = Project.find_by_hashid!(params[:project]) if params[:project].present?
      @plots = @project.present? ? @project.plots : Plot.includes(:project)

      respond_to do |format|
        format.html do
          @plots = @plots.reorder(id: :desc).page(params[:page])
          render :index
        end
        format.csv do
          @plots = @plots.with_attached_hero_image
          render_csv('plots')
        end
      end
    end

    def show; end

    def flight_area
      kml = PlotFlightAreaKmlService.call(@plot)
      return redirect_to admin_plot_path(@plot), alert: 'This plot is too narrow for a flight area.' if kml.nil?

      send_data kml,
                type: 'application/vnd.google-earth.kml+xml',
                filename: "#{@plot.title.parameterize}-flight-area.kml"
    end

    def tile_video_route
      zip = TileVideoRouteExportService.call(tiles_to_film)
      return redirect_to admin_plot_path(@plot), alert: 'There are no tiles in this plot to film.' if zip.nil?

      send_data zip, type: 'application/zip', filename: "#{@plot.title.parameterize}-tile-video-route.zip"
    end

    def new
      project = Project.find_by_hashid(params[:project_id]) if params[:project_id].present?
      @plot = Plot.new(project:)
    end

    def edit; end

    def create
      @plot = Plot.new(plot_params)
      if @plot.save
        PlotTilesPopulateJob.perform_later(@plot.id)

        redirect_to admin_plot_path(@plot), notice: 'Plot was successfully created.'
      else
        render :new, status: :unprocessable_content
      end
    end

    def update
      if @plot.update(plot_params)
        if @plot.previous_changes.key?('polygon')
          @plot.update!(tile_population_status: :pending)
          PlotTilesPopulateJob.perform_later(@plot.id)
        end

        redirect_to admin_plot_path(@plot), notice: 'Plot was successfully updated.'
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    def set_plot
      @plot = Plot.find_by_hashid!(params[:id])
    end

    # Every tile of the plot when asked for, otherwise just those with a usable subscription
    def tiles_to_film
      params[:tiles] == 'all' ? @plot.tiles : @plot.tiles.unavailable.merge(Subscription.usable)
    end

    def plot_params
      params.expect(plot: [:title, :description, :polygon, :project_id, :hero_image, :hero_image_url, :remove_hero_image, { images: [] }])
    end
  end
end
