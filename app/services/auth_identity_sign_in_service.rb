# frozen_string_literal: true

# Finds, links or creates the User for an OmniAuth sign-in (see docs/adr/0001-google-login-and-auth-identities.md):
#
# 1. An existing auth identity for the provider's uid signs its user in.
# 2. Otherwise the provider must report a verified email. That email matching an existing user links the
#    auth identity to them, and the user's password is replaced because password sign-up never verified
#    that they own the email.
# 3. Otherwise a new user is created.
class AuthIdentitySignInService
  Result = Struct.new(:user, :outcome, keyword_init: true) do
    def success?
      user.present?
    end
  end

  class << self
    def call(auth, referral_token: nil)
      new(auth, referral_token:).call
    end
  end

  def initialize(auth, referral_token: nil)
    @provider = auth.provider.to_s
    @uid = auth.uid.to_s
    @info = auth.info
    @referral_token = referral_token
  end

  def call
    identity = AuthIdentity.find_by(provider:, uid:)
    return Result.new(user: identity.user, outcome: :existing) if identity
    return Result.new(outcome: :unverified_email) unless verified_email?

    existing_user = User.find_by(email:)
    existing_user ? link(existing_user) : create_user
  end

  private

  attr_reader :provider, :uid, :info, :referral_token

  def email
    info.email.to_s.strip.downcase
  end

  def verified_email?
    email.present? && ActiveModel::Type::Boolean.new.cast(info.email_verified)
  end

  def link(user)
    User.transaction do
      user.auth_identities.create!(provider:, uid:)
      replace_password(user)
    end
    Result.new(user:, outcome: :linked)
  rescue ActiveRecord::RecordInvalid
    # The user already has a different account with this provider
    Result.new(outcome: :provider_conflict)
  end

  # The password was chosen at sign-up without proving ownership of the email, so it can't be trusted
  # any more; replace it and end any remember-me sessions.
  def replace_password(user)
    user.update!(password: SecureRandom.base58(32))
    user.forget_me!
  end

  def create_user
    user = User.transaction do
      User.create!(email:, first_name: info.first_name, last_name: info.last_name,
                   password: SecureRandom.base58(32), referrer:).tap do |new_user|
        new_user.auth_identities.create!(provider:, uid:)
      end
    end
    Result.new(user:, outcome: :created)
  end

  def referrer
    return if referral_token.blank?

    User.find_by(referral_token:)
  end
end
