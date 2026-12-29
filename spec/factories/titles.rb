FactoryBot.define do
  factory :title do
    kind { "movie" }
    sequence(:tmdb_id) { |number| 1_000_000 + number }
    sequence(:title) { |number| "Title #{number}" }

    # A row that the AniList import left: it has no TMDB data and is not valid any more, so it
    # is saved without the validations. It goes away with the AniList columns.
    trait :legacy_anilist do
      kind { nil }
      tmdb_id { nil }
      title { nil }
      sequence(:anilist_id) { |number| number }

      to_create { |instance| instance.save!(validate: false) }
    end

    trait :with_poster do
      poster_path { "/poster.jpg" }
    end
  end
end
