# frozen_string_literal: true

class AuthIdentity < ApplicationRecord
  PROVIDER_NAMES = { 'google_oauth2' => 'Google', 'linkedin' => 'LinkedIn' }.freeze

  belongs_to :user

  validates :provider, inclusion: { in: PROVIDER_NAMES.keys }
  validates :uid, presence: true, uniqueness: { scope: :provider }
  validates :provider, uniqueness: { scope: :user_id }

  def provider_name
    PROVIDER_NAMES.fetch(provider)
  end
end
