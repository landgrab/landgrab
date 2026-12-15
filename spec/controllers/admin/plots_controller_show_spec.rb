# frozen_string_literal: true

RSpec.describe Admin::PlotsController do
  render_views

  let(:admin) { create(:user, admin: true) }
  let(:plot) { create(:plot) }

  before { sign_in(admin, scope: :user) }

  describe 'GET show' do
    it 'links to a new post about the plot' do
      get :show, params: { id: plot.hashid }

      link = response.parsed_body.xpath("//a[normalize-space()='Create a post about this plot']").first
      expect(link['href']).to eq new_admin_post_path(postable_type: 'Plot', postable_id: plot.hashid)
    end

    it 'links to download the plot flight area as KML' do
      get :show, params: { id: plot.hashid }

      link = response.parsed_body.xpath("//a[normalize-space()='Download flight area (KML)']").first
      expect(link['href']).to eq flight_area_admin_plot_path(plot)
    end
  end

  describe 'GET show tile video route form' do
    before { get :show, params: { id: plot.hashid } }

    let(:form) { response.parsed_body.at_xpath("//form[@action='#{tile_video_route_admin_plot_path(plot)}']") }

    it 'downloads with GET' do
      expect(form['method']).to eq 'get'
    end

    it 'offers tiles with a usable subscription, selected by default, or all tiles' do
      choices = form.xpath('.//input[@type="radio"]').to_h { |radio| [radio['value'], radio['checked'].present?] }

      expect(choices).to eq('usable' => true, 'all' => false)
    end
  end

  describe 'GET show posts list' do
    def attach_posts(count)
      create_list(:post, count).each { |post| create(:post_association, post:, postable: plot) }
    end

    it 'lists all posts with no view-all link when there are 5 or fewer' do
      attach_posts(5)

      get :show, params: { id: plot.hashid }

      expect(response.parsed_body.xpath("//a[starts-with(normalize-space(), 'View all')]")).to be_empty
    end

    it 'lists only 5 posts and links to the filtered posts index when there are more' do
      attach_posts(6)

      get :show, params: { id: plot.hashid }

      link = response.parsed_body.xpath("//a[normalize-space()='View all 6 posts']").first
      expect(link['href']).to eq admin_posts_path(plot: plot.hashid)
    end
  end
end
