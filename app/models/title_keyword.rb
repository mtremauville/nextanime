class TitleKeyword < ApplicationRecord
  belongs_to :title
  belongs_to :keyword

  validates :keyword_id, uniqueness: { scope: :title_id }
end
