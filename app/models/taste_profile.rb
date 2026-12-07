class TasteProfile < ApplicationRecord
  TOP_GENRES_LIMIT = 5
  TOP_KEYWORDS_LIMIT = 8
  DOMINANT_LIMIT = 8

  # One genre or tag the profile loves, with the weight of its affinity.
  Taste = Data.define(:name, :weight, :kind)

  belongs_to :user
  has_many :swipes, dependent: :destroy
  has_many :recommendations, dependent: :destroy

  validates :user_id, uniqueness: true

  def record_swipe(anime, liked:)
    transaction do
      swipe = swipes.find_or_initialize_by(title: anime)
      swipe.update!(liked: liked)
      refresh_weights!
      swipe
    end
  end

  # Recomputed from every swipe, so a change of mind never leaves stale weights behind.
  def refresh_weights!
    update!(TasteProfileCalculator.new(self).call)
  end

  def swiped_anime_ids
    swipes.pluck(:title_id)
  end

  # Starts the profile from scratch: the owner and the watchlist stay untouched.
  def reset!
    transaction do
      swipes.destroy_all
      recommendations.destroy_all
      refresh_weights!
    end
  end

  def likes_count = swipes.where(liked: true).count

  def top_genres(limit = TOP_GENRES_LIMIT) = best_weights(genre_weights, limit)

  def top_keywords(limit = TOP_KEYWORDS_LIMIT) = best_weights(keyword_weights, limit)

  # The genres and the tags the profile loves most, mixed, the most loved first.
  def dominant_tastes(limit = DOMINANT_LIMIT)
    genres = top_genres(limit).map { |name, weight| Taste.new(name: name, weight: weight, kind: :genre) }
    tags = top_keywords(limit).map { |name, weight| Taste.new(name: name, weight: weight, kind: :tag) }

    (genres + tags).max_by(limit, &:weight)
  end

  private

  def best_weights(weights, limit)
    weights.select { |_name, weight| weight.positive? }.max_by(limit) { |_name, weight| weight }
  end
end
