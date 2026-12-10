FactoryBot.define do
  factory :title do
    sequence(:anilist_id) { |number| number }
    sequence(:title_romaji) { |number| "Title #{number}" }
    format { :tv }
    airing_status { :finished }
    episodes { 12 }

    trait :tmdb_movie do
      anilist_id { nil }
      title_romaji { nil }
      format { nil }
      airing_status { nil }
      episodes { nil }
      kind { "movie" }
      sequence(:tmdb_id) { |number| 1_000 + number }
      sequence(:title) { |number| "Film #{number}" }
    end

    trait :with_poster do
      poster_path { "/poster.jpg" }
    end
  end
end
