# frozen_string_literal: true

RSpec.describe Admin::SubscriptionsController do
  render_views

  before do
    sign_in(create(:user, admin: true), scope: :user)
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
  end

  describe 'GET index' do
    it 'says there are no subscriptions without drawing an empty table' do
      get :index

      expect(response.body).to include('No subscriptions found')
      expect(response.body).to have_no_css('table')
    end

    it 'lists subscriptions in a table' do
      subscription = create(:subscription)

      get :index

      expect(response.body).to have_css('table', text: subscription.hashid)
    end

    it "lists only the chosen project's subscriptions" do
      subscription, other = create_list(:subscription, 2)

      get :index, params: { project: subscription.project.hashid }

      expect(response.body).to have_css('table', text: subscription.hashid)
      expect(response.body).to have_no_css('table', text: other.hashid)
      expect(response.body).to have_select('project', selected: subscription.project.title)
    end
  end
end
