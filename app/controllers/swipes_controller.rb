class SwipesController < ApplicationController
  include CurrentTasteProfile

  before_action :require_account

  PROGRESS_TARGET = "deck-progress".freeze
  DECK_TARGET = "swipe-deck".freeze
  TASTE_TARGET = "taste-profile-panel".freeze

  # The kinds the address can ask for, as the catalog names them.
  KINDS = { "movies" => "movie", "series" => "tv" }.freeze

  rescue_from ActiveRecord::RecordInvalid, ArgumentError, with: :unprocessable

  def index
    @kind = params[:kind] if KINDS.key?(params[:kind])
    swiped_ids = swiped_anime_ids
    swipe_session = SwipeSession.new(session, swiped_anime_ids: swiped_ids, kind: KINDS[@kind])
    @animes = swipe_session.animes
    @completed = swipe_session.completed
    @dominant_tastes = existing_taste_profile&.dominant_tastes || []
    @deck_finished = @animes.empty? && swiped_ids.any?
  end

  def create
    anime = Title.find(swipe_params[:title_id])
    current_taste_profile.record_swipe(anime, liked: liked_param)

    respond_to do |format|
      format.turbo_stream { render turbo_stream: [ deck_stream, taste_panel_stream ] }
      format.any { head :created }
    end
  end

  private

  def require_account
    return if user_signed_in?
    return head(:unauthorized) unless action_name == "index"

    store_location_for(:user, request.fullpath)
    redirect_to new_user_registration_path, alert: t("swipes.account_required")
  end

  def swipe_params
    params.permit(:title_id, :liked, :position, :total)
  end

  def liked_param
    ActiveModel::Type::Boolean.new.cast(swipe_params[:liked])
  end

  def position_param
    swipe_params[:position].to_i
  end

  def total_param
    swipe_params[:total].to_i
  end

  # The position is the next card to show: one past the total means the session is over,
  # and the cards already swiped are the ones before the position.
  def deck_stream
    if position_param == total_param + 1
      turbo_stream.replace(DECK_TARGET, Molecules::DeckFinishedComponent.new(new_session_href: discover_path(kind: chosen_kind), focus_on_render: true))
    else
      turbo_stream.replace(PROGRESS_TARGET, Molecules::DeckProgressComponent.new(completed: position_param - 1, total: total_param))
    end
  end

  # The panel follows what the swipe has just taught to the profile.
  def taste_panel_stream
    panel = Organisms::TasteProfilePanelComponent.new(href: profile_path, tastes: current_taste_profile.dominant_tastes)
    turbo_stream.replace(TASTE_TARGET, panel)
  end

  # The choice of the session in progress, as the address names it.
  def chosen_kind
    KINDS.key(session[SwipeSession::KIND_KEY])
  end

  def unprocessable
    head :unprocessable_content
  end
end
