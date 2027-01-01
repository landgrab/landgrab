# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Signing in with Google' do
  around do |example|
    OmniAuth.config.test_mode = true
    OmniAuth.config.logger = Logger.new(nil)
    example.run
  ensure
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  def mock_google(email_verified: true)
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: 'google_oauth2',
      uid: 'google-uid-1',
      info: { email: 'freya@example.com', email_verified:, first_name: 'Freya', last_name: 'Stark' }
    )
  end

  def start_google_sign_in
    post user_google_oauth2_omniauth_authorize_path
    expect(response).to redirect_to(user_google_oauth2_omniauth_callback_path)
  end

  it 'signs a new user up and in through the whole OmniAuth round trip' do
    mock_google
    start_google_sign_in

    expect { follow_redirect! }.to change(User, :count).by(1)
    get edit_profile_path

    expect(response.body).to include('Signed in with Google')
  end

  it 'signs an existing user back in' do
    create(:auth_identity, user: create(:user, email: 'freya@example.com'), uid: 'google-uid-1')
    mock_google
    start_google_sign_in

    expect { follow_redirect! }.not_to change(User, :count)
    expect(response).to redirect_to(root_path)
  end

  it 'sends a failed sign-in back to the sign-in page with a warning' do
    OmniAuth.config.mock_auth[:google_oauth2] = :access_denied

    post user_google_oauth2_omniauth_authorize_path
    follow_redirect!

    expect(response).to redirect_to(new_user_session_path)
    expect(flash[:danger]).to include("couldn't sign you in with Google")
  end

  describe 'the Google button' do
    it 'is hidden when the credentials are not configured' do
      get new_user_session_path

      expect(response.body).not_to include('Continue with Google')
    end

    context 'when the credentials are configured' do
      before do
        allow(ENV).to receive(:[]).and_call_original
        allow(ENV).to receive(:[]).with('GOOGLE_CLIENT_ID').and_return('id')
        allow(ENV).to receive(:[]).with('GOOGLE_CLIENT_SECRET').and_return('secret')
      end

      it 'is shown on the sign-in page' do
        get new_user_session_path

        expect(response.body).to include('Continue with Google')
      end

      it 'is shown on the registration page' do
        get new_user_registration_path

        expect(response.body).to include('Continue with Google')
      end
    end
  end
end
