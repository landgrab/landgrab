# frozen_string_literal: true

RSpec.describe Admin::SubscriptionsController do
  render_views

  before do
    sign_in(create(:user, admin: true), scope: :user)
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
  end

  it 'gives the link to a subscriber with no name some text to click' do
    subscriber = create(:user, first_name: nil, last_name: nil, email: 'warden@example.com')
    create(:subscription, subscriber:)

    get :index

    expect(response.body).to have_link('warden', href: admin_user_path(subscriber))
  end
end
