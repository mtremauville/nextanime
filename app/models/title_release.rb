# One release date of a title in a country, for one of the release types of TMDB.
class TitleRelease < ApplicationRecord
  COUNTRY_CODE_FORMAT = /\A[A-Z]{2}\z/

  enum :release_type, {
    premiere: "premiere",
    theatrical_limited: "theatrical_limited",
    theatrical: "theatrical",
    digital: "digital",
    physical: "physical",
    tv: "tv"
  }, prefix: :release, validate: true

  belongs_to :title

  validates :country_code, presence: true, format: { with: COUNTRY_CODE_FORMAT }
  validates :release_date, presence: true
  validates :release_date, uniqueness: { scope: %i[title_id country_code release_type] }
end
