# frozen_string_literal: true

RSpec.describe TilesController do
  describe 'GET show with many updates about the tile' do
    render_views

    it 'lists every one of them' do
      tile = create(:tile, plot: create(:plot))
      12.times { create(:post_association, post: create(:post, published_at: 1.day.ago), postable: tile) }

      get(:show, params: { id: tile.hashid })

      column = response.parsed_body.xpath("//h2[text()='Specific Tile Updates']/..")
      expect(column.css('a.list-group-item').size).to eq(12)
    end
  end

  render_views

  describe 'GET tiles#show' do
    subject(:do_get) do
      get :show, params: { id: tile.hashid }
    end

    let(:user) { create(:user) }
    let(:subscription) { create(:subscription, subscriber: user) }
    let(:project) { create(:project) }
    let(:tile) { create(:tile) }

    before do
      sign_in(user)
    end

    context 'when signed out' do
      before do
        sign_out(user)
      end

      it 'shows progress with the tile chosen' do
        do_get

        expect(response.body).to include('Choose Tile: done')
      end

      it 'shows no progress for a tile which is already taken' do
        create(:subscription, tile:)

        do_get

        expect(response.body).not_to include('Choose Tile: done')
      end

      it 'offers to find another tile when this one is taken' do
        tile.update!(plot: create(:plot, project:))
        create(:subscription, tile:, project:)

        do_get

        expect(response.body).to include(find_tile_project_path(project))
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows sign-in link' do
        do_get

        expect(response.body).to include(new_user_session_path)
      end

      it 'shows the tile details anyway' do
        do_get

        expect(response.body).to include(tile.w3w)
      end
    end

    context 'with an available tile' do
      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows the tile' do
        do_get

        expect(response.body).to include(tile.w3w)
      end
    end

    context 'when the user has a redeemed subscription without a tile' do
      let(:tile) { create(:tile, plot: create(:plot, project:)) }
      let(:unchosen) { create(:subscription, subscriber: user, redeemer: user, project:) }

      before { unchosen }

      it 'offers a button that posts to choose the tile, not a plain link' do
        do_get

        path = choose_tile_subscription_path(unchosen, tile_hashid: tile.hashid)
        expect(response.body).to include(%(<form class="d-inline" method="post" action="#{path}">))
        expect(response.body).not_to include(%(href="#{path}"))
      end

      it 'uses the same subscription for both choose-tile buttons' do
        newer = create(:subscription, subscriber: user, redeemer: user, project:)

        do_get

        expect(response.body).to include(choose_tile_subscription_path(unchosen, tile_hashid: tile.hashid))
        expect(response.body).not_to include(choose_tile_subscription_path(newer, tile_hashid: tile.hashid))
      end
    end

    context 'when the user is subscribed to another tile in the same project' do
      let(:plot) { create(:plot, project:) }
      let(:tile) { create(:tile, plot:) }

      it 'says the subscribed tile is in this plot when it is' do
        create(:subscription, subscriber: user, tile: create(:tile, plot:), project:)

        do_get

        expect(response.body).to include('already subscribed to a tile in this plot')
      end

      it 'says the subscribed tile is in this project when it is in another plot' do
        other_plot = create(:plot, project:, polygon: 'POLYGON ((1 1, 1 1.001, 1.001 1.001, 1.001 1, 1 1))')
        create(:subscription, subscriber: user, tile: create(:tile, plot: other_plot), project:)

        do_get

        expect(response.body).to include('already subscribed to a tile in this project')
      end
    end

    context 'when the user holds two tiles in the same plot' do
      let(:plot) { create(:plot, project:) }
      let(:tile) { create(:tile, plot:) }

      before do
        create(:subscription, subscriber: user, tile:, project:)
        create(:subscription, subscriber: user, tile: create(:tile, plot:), project:)
      end

      it 'shows the older tile as theirs' do
        do_get

        expect(response.body).to include('Your subscription to this tile')
        expect(response.body).not_to include('already subscribed to a tile')
      end
    end

    context 'with a tile subscribed by current user' do
      before do
        subscription.update!(tile:)
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows the tile' do
        do_get

        expect(response.body).to include(tile.w3w)
      end

      it 'shows a message that the tile is yours' do
        do_get

        expect(response.body).to include('Your subscription to this tile')
      end
    end

    context 'with a tile gifted to the current user' do
      let(:gift) { create(:subscription, subscriber: create(:user), redeemer: user, tile:) }

      before { gift }

      it 'links to the subscription' do
        do_get

        expect(response.parsed_body.at_css("a[href='#{subscription_path(gift)}']")&.text).to eq('View Subscription')
      end
    end

    context 'with a tile subscribed by another user' do
      before do
        subscription.update!(subscriber: create(:user), tile:)
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows the tile' do
        do_get

        expect(response.body).to include(tile.w3w)
      end

      it 'shows a message that the tile is unavailable' do
        do_get

        expect(response.body).to include('Someone has already subscribed to this tile.')
      end

      it 'does not link to the subscription' do
        do_get

        expect(response.body).not_to include(subscription_path(subscription))
      end
    end

    context 'with a tile with unowned subscription' do
      before do
        subscription.update!(subscriber: nil, tile:)
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows the tile' do
        do_get

        expect(response.body).to include(tile.w3w)
      end

      it 'shows a message that the tile is unavailable' do
        do_get

        expect(response.body).to include('Someone has already subscribed to this tile.')
      end
    end
  end

  describe 'GET tiles#embed' do
    let(:tile) { create(:tile) }

    it 'hides the legend by default' do
      get :embed, params: { id: tile.hashid }

      expect(response.body).to include('data-tiles=')
      expect(response.body).not_to include('tile-legend')
    end

    it 'shows the legend in a banner with legend=1' do
      get :embed, params: { id: tile.hashid, legend: '1' }

      expect(response.parsed_body.at_css('.map-legend-banner .tile-legend')).to be_present
    end

    it 'hides the legend with legend=0' do
      get :embed, params: { id: tile.hashid, legend: '0' }

      expect(response.body).not_to include('tile-legend')
    end
  end
end
