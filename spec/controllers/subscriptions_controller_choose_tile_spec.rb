# frozen_string_literal: true

RSpec.describe SubscriptionsController do
  render_views

  describe 'routing' do
    it 'does not route GET requests, as choosing a tile changes data' do
      expect(get: '/subscriptions/abc/choose_tile/def').not_to be_routable
    end

    it 'routes POST requests' do
      expect(post: '/subscriptions/abc/choose_tile/def').to route_to(controller: 'subscriptions', action: 'choose_tile', id: 'abc', tile_hashid: 'def')
    end
  end

  describe 'POST subscriptions#choose_tile' do
    subject(:do_post) do
      post :choose_tile, params: { id: subscription.hashid, tile_hashid: tile.hashid }
    end

    let(:user) { create(:user) }
    let(:subscription) { create(:subscription, subscriber: user, redeemer: user) }
    let(:tile) { create(:tile) }

    before do
      sign_in(user)
    end

    it 'sets successful flash message' do
      do_post

      expect(flash['notice']).to include("You've chosen this tile")
    end

    it 'sets the chosen tile on the subscription' do
      expect { do_post }.to change { subscription.reload.tile_id }.to(tile.id)
    end

    it 'redirects to the tile' do
      do_post

      expect(response).to redirect_to(tile_path(tile))
    end

    context 'when the tile is in a different project' do
      let(:tile) { create(:tile, plot: create(:plot)) }

      it 'does not set the tile' do
        expect { do_post }.not_to(change { subscription.reload.tile_id })
      end

      it 'explains why' do
        do_post

        expect(flash['danger']).to include('different project')
      end
    end

    context 'when the subscription belongs to another user' do
      let(:subscription) { create(:subscription, subscriber: create(:user), redeemer: create(:user)) }

      it 'does not set the tile' do
        expect { do_post }.not_to(change { subscription.reload.tile_id })
      end

      it 'explains why rather than returning a 404' do
        do_post

        expect(flash[:danger]).to include('only choose tiles for your own subscriptions')
      end
    end

    context 'when signed out' do
      before do
        sign_out(user)
      end

      it 'redirects to sign-in' do
        do_post

        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when subscription was already redeemed against another tile' do
      let(:alt_tile) { create(:tile) }

      before do
        subscription.update!(tile: alt_tile)
      end

      it 'does not update the subscription tile' do
        expect { do_post }.not_to change { subscription.reload.tile_id }.from(alt_tile.id)
      end

      it 'returns an error showing which tile was already chosen' do
        do_post

        expect(flash[:danger]).to include("already been chosen for this subscription: ///#{alt_tile.w3w}")
      end
    end

    context 'when tile already redeemed by another user' do
      before do
        subscription
        create(:subscription, tile:, redeemer: create(:user))
      end

      it 'prevents redeeming' do
        expect { do_post }.not_to(change { subscription.reload.tile_id })

        expect(flash[:danger]).to include('this tile is unavailable')
        expect(response).to redirect_to(tile_path(tile))
      end
    end
  end
end
