# The posters of the titles on the posters of the showcase (the landing page and the authentication
# pages), by the name the showcase gives them. A title that is not in the database yet, or has no
# poster, is left out: its poster then keeps the gradient it has by default.
class ShowcasePostersQuery
  # Each name gives the kind and the TMDB id of its title: TMDB numbers films and series apart,
  # so an id alone could be the wrong one.
  TITLES = {
    death_note: [ "tv", 13_916 ],
    perfect_blue: [ "movie", 10_494 ],
    cowboy_bebop: [ "tv", 30_991 ],
    chainsaw_man: [ "tv", 114_410 ],
    eighty_six: [ "tv", 100_565 ]
  }.freeze

  def call
    posters = Title.where(tmdb_id: TITLES.values.map(&:last))
                   .where.not(poster_path: nil)
                   .index_by { |title| [ title.kind, title.tmdb_id ] }

    TITLES.filter_map { |name, reference| [ name, posters[reference].poster_url ] if posters.key?(reference) }.to_h
  end
end
