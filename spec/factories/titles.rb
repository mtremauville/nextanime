FactoryBot.define do
  factory :title do
    kind { "movie" }
    sequence(:tmdb_id) { |number| 1_000_000 + number }
    sequence(:title) { |number| "Title #{number}" }

    trait :anilist do
      kind { nil }
      tmdb_id { nil }
      title { nil }
      sequence(:anilist_id) { |number| number }
      sequence(:title_romaji) { |number| "Title #{number}" }
      format { :tv }
      airing_status { :finished }
      episodes { 12 }
    end

    trait :with_poster do
      poster_path { "/poster.jpg" }
    end
  end
end
