# frozen_string_literal: true

FactoryBot.define do
  factory :auth_identity do
    user
    provider { 'google_oauth2' }
    sequence(:uid) { |n| "google-uid-#{n}" }
  end
end
