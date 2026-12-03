class RecommendationsController < ApplicationController
  include CurrentTasteProfile

  before_action :authenticate_user!

  DISPLAYED = 24
  TASTE_PILLS = 2
  KINDS = { "series" => %i[tv tv_short ona], "movies" => %i[movie] }.freeze

  # Without any like there is nothing to rank yet: the view then invites to swipe.
  def index
    taste_profile = existing_taste_profile
    @kind = params[:kind] if KINDS.key?(params[:kind])
    @tag_names = names_of(taste_profile&.top_keywords(TASTE_PILLS))
    @genre_names = names_of(taste_profile&.top_genres(TASTE_PILLS))
    return unless recommendable?(taste_profile)

    @recommendations = ranked_recommendations(taste_profile)
    @platforms_by_title = PlatformsByTitle.new(animes: @recommendations.map(&:title), country_code: current_country_code).call
    @explainer = MatchExplainer.new(taste_profile)
  end

  private

  def names_of(weights) = Array(weights).map(&:first)

  def recommendable?(taste_profile)
    taste_profile.present? && taste_profile.likes_count.positive?
  end

  def ranked_recommendations(taste_profile)
    builder = RecommendationBuilder.new(taste_profile)
    builder.call if builder.stale?

    recommendations = taste_profile.recommendations.preload(title: [ :genres, :main_studio, :keywords, { anime_tags: :tag } ])
    formats = KINDS[@kind]
    recommendations = recommendations.joins(:title).merge(Title.where(format: formats)) if formats

    recommendations.order(score: :desc, id: :asc).limit(DISPLAYED).to_a
  end
end
