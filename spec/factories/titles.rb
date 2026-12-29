FactoryBot.define do
  factory :title do
    kind { "movie" }
    sequence(:tmdb_id) { |number| 1_000_000 + number }
    sequence(:title) { |number| "Title #{number}" }

    trait :with_poster do
      poster_path { "/poster.jpg" }
    end
  end
end
