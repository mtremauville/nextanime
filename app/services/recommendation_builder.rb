# Keeps the recommendations of a taste profile up to date: the anime it has not swiped yet,
# scored against its taste, the best ones first in line.
# An explanation already stored on a recommendation survives a new score.
class RecommendationBuilder
  LIMIT = 100
  UNIQUE_KEY = %i[taste_profile_id title_id].freeze

  def initialize(taste_profile)
    @taste_profile = taste_profile
  end

  def call
    scores = best_scores
    digest = current_digest

    taste_profile.transaction do
      taste_profile.recommendations.where.not(title_id: scores.keys).delete_all
      save(scores) if scores.any?
      taste_profile.update_column(:digest, digest)
    end

    taste_profile.recommendations
  end

  # The recommendations only change with the taste and with what was swiped.
  def stale?
    taste_profile.digest != current_digest
  end

  private

  attr_reader :taste_profile

  def current_digest
    state = [ taste_profile.genre_weights.sort, taste_profile.keyword_weights.sort, taste_profile.swiped_anime_ids.sort ]

    Digest::SHA256.hexdigest(state.to_json)
  end

  def best_scores
    scorer = MatchScorer.new(taste_profile)
    scores = candidates.to_h { |anime| [ anime.id, scorer.call(anime) ] }

    scores.max_by(LIMIT) { |_anime_id, score| score }.to_h
  end

  def candidates
    Title.from_tmdb.where.not(id: taste_profile.swiped_anime_ids).includes(:genres, :keywords)
  end

  def save(scores)
    rows = scores.map { |title_id, score| { taste_profile_id: taste_profile.id, title_id: title_id, score: score } }

    Recommendation.upsert_all(rows, unique_by: UNIQUE_KEY, update_only: %i[score])
  end
end
