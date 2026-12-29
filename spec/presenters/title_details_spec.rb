require "rails_helper"

RSpec.describe TitleDetails do
  def title_with(kind: "movie", genres: [], keywords: [], **attributes)
    title = create(:title, :tmdb_movie, kind: kind, **attributes, genres: genres.map { |name| create(:genre, name: name) })
    keywords.each { |name| create(:title_keyword, title: title, keyword: create(:keyword, name: name)) }
    title.reload
  end

  def series_with(**attributes) = title_with(kind: "tv", **attributes)

  def details_of(title) = described_class.new(title)

  describe "#eyebrow" do
    it "joins the kind and the year of a film" do
      title = title_with(release_date: Date.new(2010, 7, 16))

      expect(details_of(title).eyebrow).to eq("Film · 2010")
    end

    it "joins the kind and the year of a series" do
      title = series_with(release_date: Date.new(2022, 10, 12))

      expect(details_of(title).eyebrow).to eq("Série · 2022")
    end

    it "gives the kind alone when the release date is unknown" do
      expect(details_of(title_with).eyebrow).to eq("Film")
    end

    it "is empty when nothing is known" do
      expect(details_of(create(:title, :anilist)).eyebrow).to be_nil
    end
  end

  describe "#meta" do
    {
      136 => "2 h 16", 120 => "2 h", 125 => "2 h 05", 45 => "45 min"
    }.each do |minutes, label|
      it "gives #{minutes} minutes of a film as #{label}" do
        expect(details_of(title_with(runtime: minutes)).meta).to eq(label)
      end
    end

    it "is empty for a film whose duration is unknown" do
      expect(details_of(title_with).meta).to be_nil
    end

    it "leaves the seasons out for a film" do
      expect(details_of(title_with(runtime: 90, number_of_seasons: 2)).meta).to eq("1 h 30")
    end

    it "gives the seasons and the episodes of a series" do
      title = series_with(number_of_seasons: 3, number_of_episodes: 30)

      expect(details_of(title).meta).to eq("3 saisons · 30 épisodes")
    end

    it "uses the singular for one season" do
      title = series_with(number_of_seasons: 1, number_of_episodes: 8)

      expect(details_of(title).meta).to eq("1 saison · 8 épisodes")
    end

    it "keeps the episodes alone when the seasons are unknown" do
      expect(details_of(series_with(number_of_episodes: 30)).meta).to eq("30 épisodes")
    end

    it "keeps the seasons alone when the episodes are unknown" do
      expect(details_of(series_with(number_of_seasons: 2)).meta).to eq("2 saisons")
    end

    it "is empty for a series that TMDB does not describe yet" do
      expect(details_of(series_with(number_of_seasons: 0, number_of_episodes: 0)).meta).to be_nil
    end
  end

  describe "#genre_labels" do
    it "lists every genre, not only the first ones" do
      title = title_with(genres: %w[Action Drama Horror Thriller])

      expect(details_of(title).genre_labels).to match_array(%w[Action Drama Horror Thriller])
    end
  end

  describe "#status_label" do
    {
      "Returning Series" => "En cours", "Ended" => "Terminé", "Canceled" => "Annulé",
      "In Production" => "En production", "Planned" => "Prévu", "Released" => "Sorti"
    }.each do |status, label|
      it "names the status #{status} of TMDB #{label}" do
        expect(details_of(title_with(status: status)).status_label).to eq(label)
      end
    end

    it "gives a status that is not translated as TMDB sends it" do
      expect(details_of(title_with(status: "Something New")).status_label).to eq("Something New")
    end

    it "is empty when the status is unknown" do
      expect(details_of(title_with).status_label).to be_nil
    end
  end

  describe "#rating_label" do
    it "shows the average vote out of 10" do
      title = title_with(vote_average: 7.84, vote_count: 120)

      expect(details_of(title).rating_label).to eq("7,8 / 10")
    end

    it "is empty when nobody has voted" do
      expect(details_of(title_with(vote_average: 0.0, vote_count: 0)).rating_label).to be_nil
    end

    it "is empty when TMDB gives no average" do
      expect(details_of(title_with(vote_average: nil, vote_count: 10)).rating_label).to be_nil
    end
  end

  describe "#keywords" do
    it "lists the keywords alphabetically" do
      title = title_with(keywords: [ "Surnaturel", "Démons", "Humour noir" ])

      expect(details_of(title).keywords).to eq([ "Démons", "Humour noir", "Surnaturel" ])
    end

    it "keeps the twelve first" do
      title = title_with(keywords: (1..15).map { |index| format("Keyword %02d", index) })

      expect(details_of(title).keywords.size).to eq(12)
      expect(details_of(title).keywords.last).to eq("Keyword 12")
    end

    it "is empty without keywords" do
      expect(details_of(title_with).keywords).to eq([])
    end
  end

  describe "#synopsis" do
    it "gives the overview" do
      expect(details_of(title_with(overview: "Denji fuses with Pochita.")).synopsis).to eq("Denji fuses with Pochita.")
    end

    it "is empty when the overview is blank" do
      expect(details_of(title_with(overview: "  ")).synopsis).to be_nil
    end
  end

  describe "#information" do
    it "lists what is known about a film as label and value pairs" do
      title = title_with(
        release_date: Date.new(2010, 7, 16), runtime: 148, status: "Released", vote_average: 8.4, vote_count: 100
      )

      expect(details_of(title).information).to eq(
        [ [ "Date de sortie", "16 juillet 2010" ], [ "Durée", "2 h 28" ], [ "Statut", "Sorti" ], [ "Note TMDB", "8,4 / 10" ] ]
      )
    end

    it "lists what is known about a series, with its next broadcast" do
      next_broadcast = Date.current + 10
      title = series_with(
        release_date: Date.new(2019, 4, 1), status: "Returning Series", number_of_seasons: 3,
        number_of_episodes: 30, next_air_date: next_broadcast
      )

      expect(details_of(title).information).to eq(
        [
          [ "Première diffusion", "1 avril 2019" ], [ "Statut", "En cours" ], [ "Saisons", "3" ],
          [ "Épisodes", "30" ], [ "Prochaine diffusion", I18n.l(next_broadcast, format: :title) ]
        ]
      )
    end

    it "leaves out what is unknown" do
      expect(details_of(title_with(runtime: 90)).information).to eq([ [ "Durée", "1 h 30" ] ])
    end

    it "leaves out the seasons and the episodes that TMDB counts as zero" do
      labels = details_of(series_with(number_of_seasons: 0, number_of_episodes: 0)).information.map(&:first)

      expect(labels).not_to include("Saisons", "Épisodes")
    end

    it "keeps a broadcast that is today" do
      labels = details_of(series_with(next_air_date: Date.current)).information.map(&:first)

      expect(labels).to include("Prochaine diffusion")
    end

    it "leaves out a broadcast that is already past" do
      labels = details_of(series_with(next_air_date: Date.current - 1)).information.map(&:first)

      expect(labels).not_to include("Prochaine diffusion")
    end
  end
end
