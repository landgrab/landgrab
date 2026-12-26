# frozen_string_literal: true

# The "all updates" pages of tiles, plots, projects and teams
RSpec.describe 'Updates pages' do
  include Devise::Test::IntegrationHelpers

  before { sign_in(create(:user)) }

  let(:tile) { create(:tile, plot: create(:plot)) }

  def publish_post_about(postable)
    create(:post, published_at: 1.day.ago).post_associations.create!(postable:)
  end

  it 'counts and lists the updates for a tile' do
    publish_post_about(tile)

    get posts_tile_path(tile)

    expect(response.parsed_body.text.squish).to include("#{tile.w3w} has 1 related update:")
  end

  it 'says when a plot has no updates yet' do
    get posts_plot_path(tile.plot)

    expect(response.parsed_body.text).to include("There aren't any updates posted for this plot yet.")
  end

  it 'says when a project has no updates yet' do
    get posts_project_path(tile.project)

    expect(response.parsed_body.text).to include("There aren't any updates posted for this project yet.")
  end

  it 'counts and lists the updates for a team' do
    team = create(:team)
    publish_post_about(team)

    get posts_team_path(team)

    expect(response.parsed_body.text.squish).to include("#{team.title} has 1 related update:")
  end
end
