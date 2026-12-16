# frozen_string_literal: true

FactoryBot.define do
  factory :bulletin_delivery do
    deliverable factory: :bulletin
    user
  end

  factory :redemption_invite_delivery do
    deliverable factory: :redemption_invite
    user { nil }
    email { 'recipient@example.com' }
  end

  factory :redemption_reminder_delivery do
    deliverable factory: :subscription
    user
    metadata { { reminder_days: 3 } }
  end

  factory :tile_reminder_delivery do
    deliverable factory: :subscription
    user
    metadata { { reminder_days: 3 } }
  end

  factory :subscription_confirmation_delivery do
    deliverable factory: :subscription
    user
  end
end
