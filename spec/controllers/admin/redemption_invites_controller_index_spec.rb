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
end
