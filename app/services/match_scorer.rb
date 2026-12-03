# Tells how close an anime is to a taste profile, from 0 (everything the profile
# rejects) to 1 (everything it loves), 0.5 being neutral.
# The genres and the keywords of the anime are compared with the affinities of the profile;
# the keywords weigh more because they tell two anime of the same genre apart.
class MatchScorer
  GENRE_SHARE = 0.4
  KEYWORD_SHARE = 0.6
  PRECISION = 4

  def initialize(taste_profile)
    @genre_weights = taste_profile.genre_weights
    @keyword_weights = taste_profile.keyword_weights
  end

  def call(anime)
    score(anime.genres.map(&:name), anime.keywords.map(&:name))
  end

  def percentage(anime) = (call(anime) * 100).round

  # Scores many anime at once, by id. It reads the rows of the join tables and builds
  # no model, which is what makes it fast for a whole catalogue.
  def scores(anime_ids)
    return {} if anime_ids.empty?

    genre_names = genre_names_by_anime(anime_ids)
    keyword_names = keyword_names_by_anime(anime_ids)
    anime_ids.to_h { |id| [ id, score(genre_names.fetch(id, []), keyword_names.fetch(id, [])) ] }
  end

  private

  attr_reader :genre_weights, :keyword_weights

  def score(genre_names, keyword_names)
    affinity = blend(affinity_of(genre_names, genre_weights), affinity_of(keyword_names, keyword_weights))
    ((affinity + 1) / 2).round(PRECISION)
  end

  def genre_names_by_anime(anime_ids)
    names_by_anime(TitleGenre.where(title_id: anime_ids).joins(:genre).pluck(:title_id, "genres.name"))
  end

  def keyword_names_by_anime(anime_ids)
    names_by_anime(TitleKeyword.where(title_id: anime_ids).joins(:keyword).pluck(:title_id, "keywords.name"))
  end

  def names_by_anime(rows)
    rows.group_by(&:first).transform_values { |group| group.map(&:last) }
  end

  # An affinity goes from -1 to 1. A side the anime has nothing on does not weigh in.
  def blend(genre_affinity, keyword_affinity)
    return 0.0 if genre_affinity.nil? && keyword_affinity.nil?
    return keyword_affinity if genre_affinity.nil?
    return genre_affinity if keyword_affinity.nil?

    (GENRE_SHARE * genre_affinity) + (KEYWORD_SHARE * keyword_affinity)
  end

  # The average of what the profile thinks of each name; a name it does not know counts for nothing.
  def affinity_of(names, weights)
    return if names.empty?

    names.sum { |name| weights.fetch(name, 0.0) } / names.size
  end
end
