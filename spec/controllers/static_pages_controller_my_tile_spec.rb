# frozen_string_literal: true

RSpec.describe StaticPagesController do
  describe 'GET static_pages#my_tile' do
    subject(:do_get) do
      get :my_tile
    end

    let(:user) { create(:user) }
    let(:subscription) { create(:subscription, subscriber: user) }
    let(:tile) { create(:tile) }

    before do
      sign_in(user)
    end

    context 'when signed out' do
      before do
        sign_out(user)
      end

      it 'redirects to sign-in' do
        do_get

        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'with no subscriptions' do
      it 'redirects to homepage' do
        do_get

        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("You don't have a subscription yet")
      end
    end

    context 'with only inactive subscriptions' do
      before { create(:subscription, subscriber: user, tile:, stripe_status: :canceled) }

      it 'redirects to subscriptions' do
        do_get

        expect(response).to redirect_to(subscriptions_path)
        expect(flash[:alert]).to eq('Your subscription is not active')
      end
    end

    context 'with an active subscription but no tile chosen' do
      before { subscription }

      it 'redirects to subscriptions' do
        do_get

        expect(response).to redirect_to(subscriptions_path)
        expect(flash[:alert]).to eq("You're subscribed, but haven't chosen a tile yet!")
      end
    end

    context 'with several active tile subscriptions' do
      before do
        subscription.update!(tile:)
        create(:subscription, subscriber: user, tile: create(:tile))
      end

      it 'redirects to subscriptions' do
        do_get

        expect(response).to redirect_to(subscriptions_path)
        expect(flash[:notice]).to eq("You've got multiple active tile subscriptions; choose one to view below.")
      end
    end

    context 'with a tile redeemed by the current user as a gift' do
      before { create(:subscription, subscriber: create(:user), redeemer: user, tile:) }

      it 'redirects to the tile' do
        do_get

        expect(response).to redirect_to(tile_path(tile))
      end
    end

    context 'with a tile subscribed by current user' do
      before do
        subscription.update!(tile:)
      end

      it 'redirects to the tile' do
        do_get

        expect(response).to redirect_to(tile_path(tile))
      end
    end
  end
end
