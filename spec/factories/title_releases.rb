FactoryBot.define do
  factory :title_release do
    association :title, factory: %i[title tmdb_movie]
    country_code { "FR" }
    release_type { :theatrical }
    release_date { Date.new(2026, 3, 15) }
  end
end
