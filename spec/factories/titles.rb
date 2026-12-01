FactoryBot.define do
  factory :title do
    sequence(:anilist_id) { |number| number }
    sequence(:title_romaji) { |number| "Title #{number}" }
    format { :tv }
    airing_status { :finished }
    episodes { 12 }
  end
end
