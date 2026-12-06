# frozen_string_literal: true

RSpec.describe Admin::UsersController do
  render_views

  describe 'GET show' do
    let(:admin) { create(:user, admin: true) }
    let(:user) { create(:user) }

    before { sign_in(admin, scope: :user) }

    it "lists the user's auth identities" do
      create(:auth_identity, user:, provider: 'google_oauth2')

      get(:show, params: { id: user.hashid })

      expect(response.body).to match(/Auth Identities:.*Google \(connected/m)
    end

    it 'shows a dash when the user has none' do
      get(:show, params: { id: user.hashid })

      expect(response.body).to match(%r{Auth Identities:</strong>\s*-\s*</p>})
    end
  end
end
