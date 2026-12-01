# frozen_string_literal: true

FactoryBot.define do
  factory :subscription do
    tile { nil }
    subscriber { nil }
    project { tile&.project || association(:project) }

    sequence(:stripe_id) { |n| "sub_factory#{n}" }
    stripe_status { 'active' }
  end
end
