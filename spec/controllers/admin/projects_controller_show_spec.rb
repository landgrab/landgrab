# frozen_string_literal: true

RSpec.describe Admin::ProjectsController do
  render_views

  let(:admin) { create(:user, admin: true) }
  let(:project) { create(:project) }

  before { sign_in(admin, scope: :user) }

  describe 'GET show' do
    it 'links to a new post about the project' do
      get :show, params: { id: project.hashid }

      link = response.parsed_body.xpath("//a[normalize-space()='Create a post about this project']").first
      expect(link['href']).to eq new_admin_post_path(postable_type: 'Project', postable_id: project.hashid)
    end
  end

  describe 'GET show subscribed users' do
    def users_link
      response.parsed_body.xpath("//a[normalize-space()='list of users']").first
    end

    it 'links to the users subscribed to any of the plots' do
      plot = create(:plot, project:)

      get :show, params: { id: project.hashid }

      expect(users_link['href']).to eq admin_users_path(redeemed_subscription_to_plot: [plot.hashid])
    end

    it 'offers no link for a project without plots, which would list every user' do
      get :show, params: { id: project.hashid }

      expect(users_link).to be_nil
      expect(response.body).to include('None; this project has no plots yet.')
    end
  end

  describe 'GET show image alt text' do
    it 'describes the hero image and logo previews with the project title' do
      get :show, params: { id: project.hashid }

      alts = response.parsed_body.css('img').pluck('alt')
      expect(alts).to include("#{project.title} hero image", "#{project.title} logo")
    end
  end

  describe 'GET show posts list' do
    def attach_posts(count)
      create_list(:post, count).each { |post| create(:post_association, post:, postable: project) }
    end

    it 'lists all posts with no view-all link when there are 5 or fewer' do
      attach_posts(5)

      get :show, params: { id: project.hashid }

      expect(response.parsed_body.xpath("//a[starts-with(normalize-space(), 'View all')]")).to be_empty
    end

    it 'lists only 5 posts and links to the filtered posts index when there are more' do
      attach_posts(6)

      get :show, params: { id: project.hashid }

      link = response.parsed_body.xpath("//a[normalize-space()='View all 6 posts']").first
      expect(link['href']).to eq admin_posts_path(project: project.hashid)
    end
  end
end
