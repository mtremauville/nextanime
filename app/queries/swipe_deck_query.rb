# Builds the deck shown to a signed-in person: popular films and series that differ
# from each other, so that a few swipes already say a lot about the taste. The popular
# ones are drawn in a random order, so that each swipe session is a new deck. A kind
# ("movie" or "tv") narrows the deck to films or to series.
class SwipeDeckQuery
  DEFAULT_SIZE = 20
  CANDIDATES_LIMIT = 200

  def initialize(size: DEFAULT_SIZE, excluding: [], kind: nil, random: Random.new)
    @size = size
    @excluding = excluding
    @kind = kind
    @random = random
  end

  def call
    pool = candidates.to_a.shuffle(random: random)
    covered = Set.new

    Array.new([ size, pool.size ].min) do
      pick = pool.each_with_index.max_by { |title, rank| [ novelty(title, covered), -rank ] }.first
      pool.delete(pick)
      covered.merge(traits(pick))
      pick
    end
  end

  private

  attr_reader :size, :excluding, :kind, :random

  def candidates
    titles = Title.from_tmdb.where.not(poster_path: nil).where.not(id: excluding)
    titles = titles.where(kind: kind) if kind

    titles.includes(:genres)
          .order(Title.arel_table[:popularity].desc.nulls_last)
          .limit(CANDIDATES_LIMIT)
  end

  def novelty(title, covered)
    traits(title).count { |trait| covered.exclude?(trait) }
  end

  def traits(title)
    genres = title.genres.map { |genre| [ :genre, genre.id ] }

    [ *genres, [ :kind, title.kind ], [ :decade, decade(title) ] ].reject { |_trait, value| value.nil? }
  end

  def decade(title)
    year = title.release_date&.year
    year && (year / 10) * 10
  end
end
