FactoryBot.define do
  factory :keyword do
    sequence(:tmdb_keyword_id) { |number| number }
    sequence(:name) { |number| "keyword #{number}" }
  end
end
