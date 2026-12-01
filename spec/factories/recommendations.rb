FactoryBot.define do
  factory :recommendation do
    taste_profile
    title
    score { 0.87 }
  end
end
