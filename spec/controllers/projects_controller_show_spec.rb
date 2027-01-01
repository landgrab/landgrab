# frozen_string_literal: true

RSpec.describe ProjectsController do
  render_views

  let(:user) { create(:user) }
  let(:project) { create(:project) }
  let(:plot) { create(:plot, project:) }
  let(:tile) { create(:tile, plot:) }

  describe 'the image used when a project page is shared' do
    it 'is the hero image of the project' do
      project.update!(hero_image_url: 'https://images.example.com/project.jpg')

      get :show, params: { id: project.slug }

      expect(response.parsed_body.at_css('meta[property="og:image"]')['content']).to eq('https://images.example.com/project.jpg')
    end
  end

  describe 'GET projects#show subscribe button' do
    let(:subscribe_link) { subscriptions_path(project: project.slug) }

    it 'links guests to subscribe in this project, without showing prices' do
      create(:price, project:, amount_display: '£5 / month')

      get :show, params: { id: project.slug }

      expect(response.body).to include(subscribe_link)
      expect(response.body).not_to include('£5 / month')
    end

    it 'links a signed-in user without a subscription in the project' do
      sign_in(user)

      get :show, params: { id: project.slug }

      expect(response.body).to include(subscribe_link)
    end

    it 'omits the link for a user who already subscribes in the project' do
      sign_in(user)
      create(:subscription, subscriber: user, project:)

      get :show, params: { id: project.slug }

      expect(response.body).not_to include(subscribe_link)
    end

    it 'still links a user who only subscribes in another project' do
      sign_in(user)
      create(:subscription, subscriber: user)

      get :show, params: { id: project.slug }

      expect(response.body).to include(subscribe_link)
    end
  end

  describe 'GET projects#show addressed by hashid' do
    it 'permanently redirects to the slug URL' do
      get :show, params: { id: project.hashid }

      expect(response).to redirect_to(project_path(project.slug))
      expect(response).to have_http_status(:moved_permanently)
    end

    it 'keeps the query string' do
      get :show, params: { id: project.hashid, page: '2' }

      expect(response.location).to end_with("/projects/#{project.slug}?page=2")
    end

    it 'redirects for other project pages too' do
      get :find_tile, params: { id: project.hashid }

      expect(response).to redirect_to(find_tile_project_path(project.slug))
    end

    it 'is not found for an unknown project' do
      get :show, params: { id: 'no-such-project' }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'GET projects#show' do
    subject(:do_get) do
      get :show, params: { id: project.slug }
    end

    before do
      sign_in(user)
    end

    context 'when signed out' do
      before do
        sign_out(user)
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows sign-in link' do
        do_get

        expect(response.body).to include(new_user_session_path)
      end

      it 'shows the project details anyway' do
        do_get

        expect(response.body).to include(project.title)
      end
    end

    context 'when not subscribed to a tile and no tiles available' do
      before do
        plot
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows the project details' do
        do_get

        expect(response.body).to include(project.title)
      end

      it 'shows the plot details' do
        do_get

        expect(response.body).to include(plot.title)
      end

      it 'shows option to subscribe to the project' do
        do_get

        expect(response.body).to include('There are no tiles available')
      end
    end

    context 'when not subscribed but tiles available' do
      before do
        tile
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows the project details' do
        do_get

        expect(response.body).to include(project.title)
      end
    end

    context 'when the project has plots with tiles' do
      before do
        create(:tile, plot: create(:plot, project:, title: 'Meadow'))
      end

      it 'totals the plots and tiles' do
        do_get

        expect(response.parsed_body.css('.fs-3').map(&:text)).to eq(%w[1 1 1])
      end

      it 'outlines the plots for the plot overview, labelled with available tiles' do
        do_get

        plots = JSON.parse(response.parsed_body.at_css('[data-plots]')['data-plots'])
        expect(plots.map { |plot| plot['properties']['label'] }).to eq(['Meadow: 1 available tile'])
      end

      it "shows each plot's available tiles out of its total" do
        woodland = create(:plot, project:, title: 'Woodland', polygon: 'POLYGON ((0.01 51.5, 0.011 51.5, 0.011 51.501, 0.01 51.501, 0.01 51.5))')
        create(:subscription, tile: create(:tile, plot: woodland))
        do_get

        expect(response.parsed_body.css('.card-text').map { |text| text.text.squish })
          .to eq(['1 of 1 tile available', 'There are no tiles available'])
      end

      it 'links to the tile search' do
        do_get

        expect(response.body).to include(find_tile_project_path(project))
      end

      it 'no longer features any plots' do
        do_get

        expect(response.body).not_to include('Featured Plot')
      end
    end

    context 'when the project has no tiles' do
      before { plot }

      it 'shows no map' do
        do_get

        expect(response.parsed_body.at_css('[data-plots]')).to be_nil
      end
    end

    context 'when subscription is redeemed in current project' do
      before do
        create(:subscription, redeemer: user, project:)
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows a prompt to choose a tile' do
        do_get

        expect(response.body).to include('need to choose a tile')
      end
    end
  end

  describe 'GET projects#show image alt text' do
    let(:project) { create(:project, title: 'Wild Meadow') }

    it 'describes the hero image and logo with the project title' do
      get :show, params: { id: project.slug }

      alts = response.parsed_body.css('img').pluck('alt')
      expect(alts).to include('Wild Meadow', 'Wild Meadow logo')
    end

    it 'leaves no image without alt text' do
      get :show, params: { id: project.slug }

      expect(response.parsed_body.css('img:not([alt])')).to be_empty
    end
  end
end
