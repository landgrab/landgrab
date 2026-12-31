# frozen_string_literal: true

RSpec.describe Admin::ProjectsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  it "links each project's plot count to its plots" do
    plot = create(:plot)

    get :index

    expect(response.body).to have_link('1', href: admin_plots_path(project: plot.project.hashid))
  end
end
