# Finds the taste profile of the person signed in. A visitor has none: the profile of an
# account is created with its first swipe.
module CurrentTasteProfile
  extend ActiveSupport::Concern

  private

  # Creates the profile when there is none yet: use it when a swipe is recorded.
  def current_taste_profile
    @current_taste_profile ||= current_user.taste_profile || current_user.create_taste_profile!
  end

  # Looking at the deck must not create anything, so this only reads.
  def swiped_anime_ids
    existing_taste_profile&.swiped_anime_ids || []
  end

  def existing_taste_profile
    current_user&.taste_profile
  end
end
