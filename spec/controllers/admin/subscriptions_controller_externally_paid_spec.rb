# frozen_string_literal: true

RSpec.describe Admin::SubscriptionsController do
  render_views

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
    sign_in(create(:user, admin: true), scope: :user)
  end

  describe 'a subscription paid for outside Stripe' do
    let(:subscription) { create(:subscription, stripe_id: 'sub_externallypaid123') }

    it 'does not offer to refresh it from Stripe' do
      get :show, params: { id: subscription.hashid }

      expect(response.body).not_to include(refresh_admin_subscription_path(subscription))
    end

    it 'does not link to the Stripe dashboard' do
      get :show, params: { id: subscription.hashid }

      expect(response.body).not_to include('dashboard.stripe.com')
    end
  end

  describe 'a subscription paid through Stripe' do
    it 'offers to refresh it' do
      subscription = create(:subscription)

      get :show, params: { id: subscription.hashid }

      expect(response.body).to include(refresh_admin_subscription_path(subscription))
    end
  end
end
