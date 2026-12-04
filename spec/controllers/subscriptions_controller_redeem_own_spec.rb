# frozen_string_literal: true

RSpec.describe SubscriptionsController do
  describe 'POST subscriptions#redeem_own' do
    subject(:do_post) { post :redeem_own, params: { id: subscription.hashid } }

    let(:user) { create(:user) }
    let(:subscription) { create(:subscription, subscriber: user) }

    before { sign_in(user) }

    context 'when the subscription has not been redeemed' do
      it 'redeems it for the current user' do
        do_post

        expect(subscription.reload.redeemer).to eq(user)
        expect(response).to redirect_to(subscription_path(subscription))
      end
    end

    context 'when the current user has already redeemed it' do
      before { subscription.update!(redeemer: user) }

      it 'redirects with a notice' do
        do_post

        expect(response).to redirect_to(subscription_path(subscription))
        expect(flash[:notice]).to include('already linked')
      end
    end

    context 'when someone else has already redeemed it' do
      let(:recipient) { create(:user) }

      before { subscription.update!(redeemer: recipient) }

      it 'redirects to support without taking over the redemption' do
        do_post

        expect(response).to redirect_to(support_path)
        expect(subscription.reload.redeemer).to eq(recipient)
      end
    end
  end
end
