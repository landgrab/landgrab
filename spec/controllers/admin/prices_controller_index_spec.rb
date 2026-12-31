# frozen_string_literal: true

RSpec.describe Admin::PricesController do
  render_views

  before do
    sign_in(create(:user, admin: true), scope: :user)
    Price.delete_all
  end

  describe 'GET index' do
    before do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
    end

    it 'shows the year each price was created' do
      create(:price, created_at: Time.zone.local(2023, 3, 14, 9, 26, 53))

      get :index

      expect(response.body).to include('14 Mar 2023 09:26:53')
    end
  end

  describe 'GET index with none' do
    it_behaves_like 'an admin index with a single empty state', 'No prices found'
  end
end
