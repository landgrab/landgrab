# frozen_string_literal: true

RSpec.describe Admin::TilesController do
  render_views

  let(:admin) { create(:user, admin: true) }
  let(:tile) { create(:tile) }

  before { sign_in(admin, scope: :user) }

  describe 'GET show' do
    it 'links to a new post about the tile' do
      get :show, params: { id: tile.hashid }

      link = response.parsed_body.xpath("//a[normalize-space()='Create a post about this tile']").first
      expect(link['href']).to eq new_admin_post_path(postable_type: 'Tile', postable_id: tile.hashid)
    end
  end

  describe 'GET show posts' do
    let(:tile) { create(:tile, plot: create(:plot)) }

    def listed_titles
      response.parsed_body.css('tbody td:first-child a').map(&:text)
    end

    it 'lists a post about both the tile and its plot once' do
      post = create(:post, title: 'Hedges are in')
      create(:post_association, post:, postable: tile)
      create(:post_association, post:, postable: tile.plot)

      get :show, params: { id: tile.hashid }

      expect(listed_titles).to eq ['Hedges are in']
    end

    it 'lists posts about the tile, its plot and its project newest first' do
      create(:post_association, post: create(:post, title: 'Oldest'), postable: tile)
      create(:post_association, post: create(:post, title: 'Middle'), postable: tile.project)
      create(:post_association, post: create(:post, title: 'Newest'), postable: tile.plot)

      get :show, params: { id: tile.hashid }

      expect(listed_titles).to eq %w[Newest Middle Oldest]
    end
  end

  describe 'GET index w3w filter' do
    let!(:matching) { create(:tile, w3w: 'abc.def.ghi') }

    it 'matches a substring' do
      get :index, params: { w3w: 'c.d' }

      expect(response.body).to include(matching.hashid)
    end

    %w[% _ a_c].each do |wildcard|
      it "does not treat #{wildcard} as a wildcard" do
        get :index, params: { w3w: wildcard }

        expect(response.body).not_to include(matching.hashid)
      end
    end
  end
end
