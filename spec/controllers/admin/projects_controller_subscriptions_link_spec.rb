# frozen_string_literal: true

RSpec.describe Admin::ProjectsController do
  render_views

  before do
    sign_in(create(:user, admin: true), scope: :user)
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
  end

  it "links to the project's subscriptions" do
    subscription = create(:subscription)

    get :show, params: { id: subscription.project.to_param }

    expect(response.body).to have_link('1 subscription', href: admin_subscriptions_path(project: subscription.project.hashid))
  end
end
