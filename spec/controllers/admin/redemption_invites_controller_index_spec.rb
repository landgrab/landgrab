# frozen_string_literal: true

RSpec.describe Admin::RedemptionInvitesController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET index filtered by whether the gift has been redeemed' do
    before do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
    end

    let!(:redeemed) { create(:redemption_invite, subscription: create(:subscription, redeemer: create(:user))) }
    let!(:waiting) { create(:redemption_invite, subscription: create(:subscription)) }

    it 'lists only the invites still waiting to be redeemed' do
      get(:index, params: { redeemed: 'false' })

      expect(response.body).to have_link(waiting.subscription.hashid)
      expect(response.body).to have_no_link(redeemed.subscription.hashid)
    end

    it 'applies the same filter to the CSV export' do
      get(:index, params: { redeemed: 'true' }, format: :csv)

      expect(CSV.parse(response.body, headers: true).pluck('Redemption Invite ID')).to eq([redeemed.hashid])
    end
  end

  describe 'GET index with none' do
    it 'shows the empty message instead of an empty table' do
      get(:index)

      expect(response.body).to include('No redemption invites found')
      expect(response.body).not_to include('<table')
    end
  end
end
