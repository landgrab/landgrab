# frozen_string_literal: true

RSpec.describe Admin::PricesController do
  render_views

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
    sign_in(create(:user, admin: true), scope: :user)
  end

  it 'links to the project the price belongs to' do
    price = create(:price)

    get :show, params: { id: price.hashid }

    expect(response.parsed_body.at_css("td a[href='#{admin_project_path(price.project)}']")&.text).to eq(price.project.title)
  end
end
