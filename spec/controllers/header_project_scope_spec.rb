# frozen_string_literal: true

# The header shows the project a page belongs to, derived from the page itself
RSpec.describe 'Header project scope' do # rubocop:disable RSpec/DescribeClass
  def header_of(response)
    response.parsed_body.at_css('nav.navbar')
  end

  def brand_texts(response)
    header_of(response).css('a.navbar-brand').map { |a| a.text.squish }
  end

  # The seeded project (from db:setup) must not count towards the projects each example creates
  before do
    Project.find_each { |seeded| seeded.update!(public: false) }
    # Logo URLs are then used as given, instead of being downloaded into storage
    allow(LandgrabService).to receive(:attachments_enabled?).and_return(false)
  end

  let!(:project) { create(:project, title: 'Wild Fens') }
  let(:plot) { create(:plot, project:) }
  let(:tile) { create(:tile, plot:) }

  describe ProjectsController do
    render_views

    it 'shows the project in the header on its own pages' do
      get :show, params: { id: project.slug }

      expect(brand_texts(response)).to include('Wild Fens')
    end

    it 'shows the project logo when it has one' do
      project.update!(logo_url: 'https://example.com/fens.png')
      get :show, params: { id: project.slug }

      expect(header_of(response).at_css("img[alt='Wild Fens logo']")).to be_present
    end

    it 'offers no way to switch project when there is only one' do
      get :show, params: { id: project.slug }

      expect(header_of(response).text).not_to include('Switch project')
    end

    it 'offers a Switch project link when there are several' do
      create(:project)
      get :show, params: { id: project.slug }

      expect(header_of(response).at_css("a[href='#{projects_path}']").text).to eq('Switch project')
    end

    it 'shows no project on the chooser' do
      create(:project)
      get :index

      expect(brand_texts(response)).not_to include('Wild Fens')
    end
  end

  describe TilesController do
    render_views

    it 'takes the project from the tile' do
      get :show, params: { id: tile.hashid }

      expect(brand_texts(response)).to include('Wild Fens')
    end

    it 'shows no project for an orphaned tile' do
      get :show, params: { id: create(:tile).hashid }

      expect(brand_texts(response)).not_to include('Wild Fens')
    end
  end

  describe PlotsController do
    render_views

    it 'takes the project from the plot' do
      get :show, params: { id: plot.hashid }

      expect(brand_texts(response)).to include('Wild Fens')
    end
  end

  describe PostsController do
    render_views

    let(:post_record) { create(:post, published_at: 1.day.ago) }

    it 'takes the project from a post about one project' do
      create(:post_association, post: post_record, postable: plot)
      get :show, params: { id: post_record.hashid }

      expect(brand_texts(response)).to include('Wild Fens')
    end

    it 'shows no project for a post about only a team' do
      create(:post_association, post: post_record, postable: create(:team))
      get :show, params: { id: post_record.hashid }

      expect(brand_texts(response)).not_to include('Wild Fens')
    end
  end

  describe SubscriptionsController do
    render_views

    let(:user) { create(:user) }

    before { sign_in(user) }

    it 'takes the project from a subscription' do
      subscription = create(:subscription, subscriber: user, redeemer: user, project:)
      get :show, params: { id: subscription.hashid }

      expect(brand_texts(response)).to include('Wild Fens')
    end

    it 'shows no project on the subscriptions list until one is chosen' do
      create(:project, title: 'Other Fens')
      create(:subscription, subscriber: user, redeemer: user, project:)
      get :index

      expect(brand_texts(response)).not_to include('Wild Fens')
    end

    it 'takes the project chosen on the subscriptions list' do
      create(:project, title: 'Other Fens')
      get :index, params: { project: project.slug }

      expect(brand_texts(response)).to include('Wild Fens')
    end
  end

  describe TeamsController do
    render_views

    it 'shows no project on a team page' do
      team = create(:team)
      get :show, params: { id: team.slug }

      expect(brand_texts(response)).not_to include('Wild Fens')
    end
  end

  describe ProjectsController, 'with a team' do
    render_views

    let(:team) { create(:team, title: 'Acme', logo_url: 'https://example.com/team.png') }
    let(:user) { create(:user, team:) }

    before { project.update!(logo_url: 'https://example.com/fens.png') }

    it 'shows the project logo before the team logo' do
      sign_in(user)
      get :show, params: { id: project.slug }

      alts = header_of(response).css('img').pluck('alt')
      logos = ['Wild Fens logo', 'Acme logo']
      expect(alts.select { |alt| logos.include?(alt) }).to eq(logos)
    end
  end
end
