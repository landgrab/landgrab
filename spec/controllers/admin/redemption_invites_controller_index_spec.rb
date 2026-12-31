# frozen_string_literal: true

RSpec.describe Admin::RedemptionInvitesController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET index with none' do
    it 'shows the empty message instead of an empty table' do
      get(:index)

      expect(response.body).to include('No redemption invites found')
      expect(response.body).not_to include('<table')
    end
  end

  describe 'GET index dates' do
    let(:subscription) { create(:subscription, created_at: Time.zone.local(2026, 1, 2, 10, 30)) }
    let!(:invite) { create(:redemption_invite, subscription:) }

    it 'shows when the subscription was created' do
      get(:index)

      expect(response.body).to include(subscription.created_at.to_fs(:admin_timestamp))
    end

    it 'shows when the subscription was redeemed' do
      redeemed_at = Time.zone.local(2026, 3, 4, 15, 45)
      invite.subscription.update!(redeemer: create(:user), redeemed_at:)

      get(:index)

      expect(response.body).to include(redeemed_at.to_fs(:admin_timestamp))
    end
  end
end
