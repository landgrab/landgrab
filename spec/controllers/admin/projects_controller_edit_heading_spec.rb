# frozen_string_literal: true

RSpec.describe Admin::ProjectsController do
  render_views

  before { sign_in(create(:user, admin: true)) }

  it 'names the record being edited in the heading' do
    project = create(:project)

    get :edit, params: { id: project.slug }

    expect(response.parsed_body.at_css('h1').text.squish).to include("Project Edit - #{project.hashid}")
  end
end
