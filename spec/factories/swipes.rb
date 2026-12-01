FactoryBot.define do
  factory :swipe do
    taste_profile
    title
    liked { true }

    trait :passed do
      liked { false }
    end
  end
end
