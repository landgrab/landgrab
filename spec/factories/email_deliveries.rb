# frozen_string_literal: true

FactoryBot.define do
  factory :bulletin_delivery do
    deliverable factory: :bulletin
    user
  end
end
