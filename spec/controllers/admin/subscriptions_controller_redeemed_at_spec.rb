# frozen_string_literal: true

RSpec.describe Admin::SubscriptionsController do
  render_views

  before do
    sign_in(create(:user, admin: true), scope: :user)
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
  end

  let!(:subscription) { create(:subscription, redeemer: create(:user), redeemed_at: Time.zone.local(2026, 3, 4, 12)) }

  it 'shows when the subscription was redeemed' do
    get :show, params: { id: subscription.hashid }

    expect(response.body).to include("redeemed #{subscription.redeemed_at.to_fs(:admin_timestamp)}")
  end

  it 'includes the date in the CSV export' do
    get :index, format: :csv

    expect(CSV.parse(response.body, headers: true).first['Redeemed At']).to eq(subscription.redeemed_at.to_s)
  end
end
