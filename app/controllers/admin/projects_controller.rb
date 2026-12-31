# frozen_string_literal: true

module Admin
  class ProjectsController < BaseController
    before_action :set_project, only: %i[show edit update]

    def index
      @projects = Project.all

      respond_to do |format|
        format.html do
          @projects = @projects.with_attached_logo.includes(:plots).order(id: :desc).page(params[:page])
          render :index
        end
        format.csv do
          @projects = @projects.with_attached_logo.with_attached_hero_image
          render_csv('projects')
        end
      end
    end

    def show; end

    def new
      @project = Project.new
    end

    def edit; end

    def create
      @project = Project.new(project_params)

      if @project.save
        redirect_to admin_project_path(@project), notice: 'Project was successfully created.'
      else
        render :new, status: :unprocessable_content
      end
    end

    def update
      if @project.update(project_params)
        redirect_to admin_project_path(@project), notice: 'Project was successfully updated.'
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    def set_project
      @project = Project.find_from_param!(params[:id])
    end

    def project_params
      params
        .expect(
          project: [:title,
                    :slug,
                    :description,
                    :website,
                    :hero_image,
                    :hero_image_url,
                    :remove_hero_image,
                    :logo,
                    :logo_url,
                    :remove_logo,
                    :welcome_text,
                    :subscriber_benefits,
                    :tile_reminder_subject, :tile_reminder_body,
                    :redemption_reminder_subject, :redemption_reminder_body,
                    :subscription_confirmation_subject, :subscription_confirmation_body,
                    :public,
                    { images: [] }]
        )
    end
  end
end
