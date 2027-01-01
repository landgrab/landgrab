# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Signing in with LinkedIn' do
  around do |example|
    OmniAuth.config.test_mode = true
    OmniAuth.config.logger = Logger.new(nil)
    example.run
  ensure
    OmniAuth.config.mock_auth[:linkedin] = nil
    OmniAuth.config.test_mode = false
  end

  def mock_linkedin(email_verified: true)
    OmniAuth.config.mock_auth[:linkedin] = OmniAuth::AuthHash.new(
      provider: 'linkedin',
      uid: 'linkedin-uid-1',
      info: { email: 'freya@example.com', email_verified:, first_name: 'Freya', last_name: 'Stark' }
    )
  end

  def start_linkedin_sign_in
    post user_linkedin_omniauth_authorize_path
    expect(response).to redirect_to(user_linkedin_omniauth_callback_path)
  end

  it 'signs a new user up and in through the whole OmniAuth round trip' do
    mock_linkedin
    start_linkedin_sign_in

    expect { follow_redirect! }.to change(User, :count).by(1)
    get edit_profile_path

    expect(response.body).to include('Signed in with LinkedIn')
  end

  it 'signs an existing user back in' do
    create(:auth_identity, user: create(:user, email: 'freya@example.com'), provider: 'linkedin', uid: 'linkedin-uid-1')
    mock_linkedin
    start_linkedin_sign_in

    expect { follow_redirect! }.not_to change(User, :count)
    expect(response).to redirect_to(root_path)
  end

  it 'adds LinkedIn to a user who already signed in with Google using the same email' do
    user = create(:auth_identity, user: create(:user, email: 'freya@example.com')).user
    mock_linkedin
    start_linkedin_sign_in
    follow_redirect!

    expect(user.auth_identities.pluck(:provider)).to contain_exactly('google_oauth2', 'linkedin')
  end

  it 'sends a failed sign-in back to the sign-in page with a warning' do
    OmniAuth.config.mock_auth[:linkedin] = :access_denied

    post user_linkedin_omniauth_authorize_path
    follow_redirect!

    expect(response).to redirect_to(new_user_session_path)
    expect(flash[:danger]).to include("couldn't sign you in with LinkedIn")
  end

  describe 'the LinkedIn button' do
    it 'is hidden when the credentials are not configured' do
      get new_user_session_path

      expect(response.body).not_to include('Continue with LinkedIn')
    end

    context 'when the credentials are configured' do
      before do
        allow(ENV).to receive(:[]).and_call_original
        allow(ENV).to receive(:[]).with('LINKEDIN_CLIENT_ID').and_return('id')
        allow(ENV).to receive(:[]).with('LINKEDIN_CLIENT_SECRET').and_return('secret')
      end

      it 'is shown on the sign-in and registration pages, without a Google button' do
        [new_user_session_path, new_user_registration_path].each do |path|
          get path

          expect(response.body).to include('Continue with LinkedIn')
          expect(response.body).not_to include('Continue with Google')
        end
      end
    end
  end
end
