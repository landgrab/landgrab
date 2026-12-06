# frozen_string_literal: true

RSpec.describe AuthIdentitySignInService do
  subject(:result) { described_class.call(auth, referral_token:) }

  let(:referral_token) { nil }
  let(:uid) { '1234567890' }
  let(:email) { 'freya@example.com' }
  let(:email_verified) { true }
  let(:auth) do
    OmniAuth::AuthHash.new(
      provider: 'google_oauth2',
      uid:,
      info: { email:, email_verified:, first_name: 'Freya', last_name: 'Stark' }
    )
  end

  context 'when the uid already has an auth identity' do
    let!(:user) { create(:user, email: 'old@example.com') }

    before { create(:auth_identity, user:, uid:) }

    it 'signs that user in, whatever email Google now reports' do
      expect(result.user).to eq user
      expect(result.outcome).to eq :existing
    end

    it 'does not touch the password' do
      expect { result }.not_to(change { user.reload.encrypted_password })
    end
  end

  context 'when there is no auth identity and the email matches an existing user' do
    let!(:user) { create(:user, email:, password: 'known-password') }

    it 'links the auth identity to that user' do
      expect(result.user).to eq user
      expect(result.outcome).to eq :linked
      expect(user.auth_identities.pluck(:provider, :uid)).to eq [['google_oauth2', uid]]
    end

    it 'does not create another user' do
      expect { result }.not_to change(User, :count)
    end

    it 'matches the email regardless of case' do
      user.update!(email: 'Freya@Example.com')

      expect(result.user).to eq user
    end

    it 'replaces the existing password so it can no longer be used to sign in' do
      result

      expect(user.reload).not_to be_valid_password('known-password')
    end

    it 'ends remember-me sessions' do
      user.remember_me!

      expect { result }.to change { user.reload.remember_created_at }.to(nil)
    end

    context 'when the user is already connected to a different Google account' do
      before { create(:auth_identity, user:, uid: 'another-uid') }

      it 'refuses' do
        expect(result.user).to be_nil
        expect(result.outcome).to eq :provider_conflict
      end

      it 'leaves the password alone' do
        expect { result }.not_to(change { user.reload.encrypted_password })
      end
    end

    context 'when Google does not say the email is verified' do
      let(:email_verified) { false }

      it 'refuses, and does not link or change the password' do
        expect { result }.not_to(change { [AuthIdentity.count, user.reload.encrypted_password] })
        expect(result.outcome).to eq :unverified_email
      end
    end
  end

  context 'when there is no auth identity and no user has the email' do
    it 'creates a user with the name and email from Google' do
      expect(result.outcome).to eq :created
      expect(result.user).to have_attributes(email:, first_name: 'Freya', last_name: 'Stark', referrer: nil)
    end

    it 'gives the user the auth identity' do
      expect(result.user.auth_identities.pluck(:provider, :uid)).to eq [['google_oauth2', uid]]
    end

    it 'gives the user a password they do not know' do
      expect(result.user.encrypted_password).to be_present
    end

    context 'with a referral token' do
      let(:referrer) { create(:user) }
      let(:referral_token) { referrer.referral_token }

      it 'records the referrer' do
        expect(result.user.referrer).to eq referrer
      end
    end

    context 'with an unknown referral token' do
      let(:referral_token) { 'nobody' }

      it 'still creates the user' do
        expect(result.user).to be_persisted
        expect(result.user.referrer).to be_nil
      end
    end

    context 'when Google gives no last name' do
      before { auth.info.delete(:last_name) }

      it 'still creates the user' do
        expect(result.user).to be_persisted
        expect(result.user.last_name).to be_blank
      end
    end

    context 'when Google does not say the email is verified' do
      let(:email_verified) { false }

      it 'refuses to create a user' do
        expect { result }.not_to change(User, :count)
        expect(result.outcome).to eq :unverified_email
      end
    end

    context 'when Google gives no email' do
      let(:email) { nil }

      it 'refuses to create a user' do
        expect { result }.not_to change(User, :count)
        expect(result.outcome).to eq :unverified_email
      end
    end
  end
end
