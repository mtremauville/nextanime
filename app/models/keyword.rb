class Keyword < ApplicationRecord
  has_many :title_keywords, dependent: :destroy
  has_many :titles, through: :title_keywords

  validates :tmdb_keyword_id, presence: true, uniqueness: true
  validates :name, presence: true
end
