# frozen_string_literal: true

FactoryBot.define do
  factory :plot do
    title { 'Test Plot' }
    project
    polygon { 'POLYGON ((-0.02018 51.51576, -0.02002 51.51591, -0.01981 51.51558, -0.02018 51.51576))' }

    # For a second plot, as plots may not overlap
    trait :elsewhere do
      polygon { 'POLYGON ((1 51.5, 1.001 51.5, 1.001 51.501, 1 51.501, 1 51.5))' }
    end
  end
end
