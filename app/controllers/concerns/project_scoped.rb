# frozen_string_literal: true

# The single place a controller works out which project a page is in. A project is addressed by its
# slug; an old-style hashid URL is redirected (permanently) to the slug so each page has one URL.
module ProjectScoped
  extend ActiveSupport::Concern

  included do
    helper_method :current_project
  end

  private

  attr_reader :current_project

  # For pages whose project is implied by their record (a tile, plot, post or subscription); nil means no project scope
  def scope_to_project(project)
    @current_project = project
  end

  def set_current_project(param = params[:id])
    @current_project = Project.find_from_param!(param)
    redirect_to_canonical_project_url(param)
  end

  def redirect_to_canonical_project_url(param)
    return if param.to_s == current_project.slug

    path_params = request.path_parameters.merge(id: current_project.slug)
    redirect_to url_for(path_params.merge(request.query_parameters.symbolize_keys)), status: :moved_permanently
  end
end
