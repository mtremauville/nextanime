class AnimeStudio < ApplicationRecord
  belongs_to :title
  belongs_to :studio

  validates :studio_id, uniqueness: { scope: :title_id }
  validates :main, uniqueness: { scope: :title_id }, if: :main?
end
