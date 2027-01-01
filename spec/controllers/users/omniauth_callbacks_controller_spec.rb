# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Users::OmniauthCallbacksController do
  let(:email_verified) { true }
  let(:auth) do
    OmniAuth::AuthHash.new(
      provider: 'google_oauth2',
      uid: 'google-uid-1',
      info: { email: 'freya@example.com', email_verified:, first_name: 'Freya', last_name: 'Stark' }
    )
  end

  before do
    request.env['devise.mapping'] = Devise.mappings[:user]
    request.env['omniauth.auth'] = auth
  end

  describe 'GET #google_oauth2' do
    context 'when Google gives a verified email' do
      it 'signs the user in and redirects to the root' do
        get :google_oauth2

        expect(controller.current_user.email).to eq 'freya@example.com'
        expect(response).to redirect_to(root_path)
        expect(flash[:notice]).to eq 'Signed in with Google.'
      end

      it 'sends them back to where they were headed' do
        controller.store_location_for(:user, '/subscriptions')

        get :google_oauth2

        expect(response).to redirect_to('/subscriptions')
      end

      it 'records the referrer from the session, then forgets the token' do
        referrer = create(:user)
        session[:referral_token] = referrer.referral_token

        get :google_oauth2

        expect(controller.current_user.referrer).to eq referrer
        expect(session[:referral_token]).to be_nil
      end
    end

    context 'when the email belongs to a user who signed up with a password' do
      before { create(:user, email: 'freya@example.com') }

      it 'says the old password no longer works' do
        get :google_oauth2

        expect(flash[:notice]).to start_with('Signed in with Google. For your security, your old password no longer works.')
      end
    end

    context 'when Google does not give a verified email' do
      let(:email_verified) { false }

      it 'does not sign anyone in, and says why' do
        get :google_oauth2

        expect(controller.current_user).to be_nil
        expect(response).to redirect_to(new_user_session_path)
        expect(flash[:danger]).to include('verified email')
      end
    end

    context 'when the user already has a different Google account connected' do
      before do
        user = create(:user, email: 'freya@example.com')
        create(:auth_identity, user:, uid: 'another-uid')
      end

      it 'does not sign anyone in, and says why' do
        get :google_oauth2

        expect(controller.current_user).to be_nil
        expect(response).to redirect_to(new_user_session_path)
        expect(flash[:danger]).to include('different Google account')
      end
    end
  end

  describe 'GET #linkedin' do
    let(:auth) do
      OmniAuth::AuthHash.new(
        provider: 'linkedin',
        uid: 'linkedin-uid-1',
        info: { email: 'freya@example.com', email_verified:, first_name: 'Freya', last_name: 'Stark' }
      )
    end

    it 'signs the user in and names LinkedIn' do
      get :linkedin

      expect(controller.current_user.email).to eq 'freya@example.com'
      expect(flash[:notice]).to eq 'Signed in with LinkedIn.'
    end

    context 'when LinkedIn does not give a verified email' do
      let(:email_verified) { false }

      it 'does not sign anyone in, and names LinkedIn in the reason' do
        get :linkedin

        expect(controller.current_user).to be_nil
        expect(flash[:danger]).to start_with("LinkedIn didn't give us a verified email")
      end
    end
  end
end
