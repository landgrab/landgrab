# frozen_string_literal: true

# The homepage passes people on to a project, so messages set on the way there must survive the extra redirect
RSpec.describe 'Messages passed on by the homepage' do
  include Devise::Test::IntegrationHelpers

  # The seeded project (from db:setup) must not count towards the projects each example creates
  before { Project.find_each { |project| project.update!(public: false) } }

  def follow_all_redirects
    follow_redirect! while response.redirect?
  end

  it 'still says someone has logged in when there is a single public project' do
    create(:project)
    user = create(:user, password: 'a-long-password')

    post user_session_path, params: { user: { email: user.email, password: 'a-long-password' } }
    follow_all_redirects

    expect(response.parsed_body.css('.alert').text).to include('Logged in successfully.')
  end

  it 'still says why there is no tile to show when there are several public projects' do
    create_list(:project, 2)
    sign_in(create(:user))

    get my_tile_path
    follow_all_redirects

    expect(response.parsed_body.css('.alert').text).to include("You don't have a subscription yet")
  end
end
