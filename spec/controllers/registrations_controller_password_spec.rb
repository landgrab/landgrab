# frozen_string_literal: true

RSpec.describe RegistrationsController do
  render_views

  let(:user) { create(:user) }

  before do
    request.env['devise.mapping'] = Devise.mappings[:user]
    sign_in(user)
  end

  describe 'GET edit_password' do
    it 'explains how to set a password to someone who signs in with another service' do
      user.auth_identities.create!(provider: 'google_oauth2', uid: '123')

      get :edit_password

      expect(response.body).to include('Forgot your password?')
    end

    it 'says nothing extra to someone who only has a password' do
      get :edit_password

      expect(response.body).not_to include('Forgot your password?')
    end
  end
end
