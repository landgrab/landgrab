# frozen_string_literal: true

RSpec.describe RegistrationsController do
  render_views

  let(:user) { create(:user) }

  before do
    request.env['devise.mapping'] = Devise.mappings[:user]
    sign_in(user)
  end

  describe 'PUT registrations#update' do
    it 'stays on the password page when the current password is wrong' do
      put :update, params: { user: { password: 'new-password', password_confirmation: 'new-password', current_password: 'wrong' } }

      expect(response.body).to include('Current password is invalid').and include('Update Password')
      expect(response.body).not_to include('Update Profile')
      expect(user.reload.valid_password?('password')).to be(true)
    end

    it 'stays on the profile page when the profile is invalid' do
      put :update, params: { user: { email: 'not-an-email' } }

      expect(response.body).to include('Update Profile')
    end

    it 'changes the password when the current password is right' do
      put :update, params: { user: { password: 'new-password', password_confirmation: 'new-password', current_password: 'password' } }

      expect(response).to redirect_to(edit_profile_path)
      expect(user.reload.valid_password?('new-password')).to be(true)
    end
  end
end
