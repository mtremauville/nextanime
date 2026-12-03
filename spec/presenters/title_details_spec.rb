require "rails_helper"

RSpec.describe TitleDetails do
  BLANK = {
    format: nil, start_date: nil, episodes: nil, airing_status: nil, season: nil,
    season_year: nil, average_score: nil, description: nil
  }.freeze

  def anime_with(studio: nil, genres: [], keywords: [], **attributes)
    anime = create(:title, **BLANK, **attributes, genres: genres.map { |name| create(:genre, name: name) })
    create(:anime_studio, title: anime, studio: create(:studio, name: studio), main: true) if studio
    keywords.each { |name| create(:title_keyword, title: anime, keyword: create(:keyword, name: name)) }
    anime.reload
  end

  def details_of(anime) = described_class.new(anime)

  describe "#eyebrow" do
    it "joins the format, the year and the status" do
      anime = anime_with(format: :tv, start_date: Date.new(2022, 10, 12), airing_status: :finished)

      expect(details_of(anime).eyebrow).to eq("Série · 2022 · Terminé")
    end

    it "leaves out the status when it is unknown" do
      anime = anime_with(format: :tv, start_date: Date.new(2022, 10, 12))

      expect(details_of(anime).eyebrow).to eq("Série · 2022")
    end

    it "is empty when nothing is known" do
      expect(details_of(anime_with).eyebrow).to be_nil
    end
  end

  describe "#meta" do
    it "joins the main studio and the number of episodes" do
      expect(details_of(anime_with(studio: "MAPPA", episodes: 12)).meta).to eq("MAPPA · 12 épisodes")
    end
  end

  describe "#genre_labels" do
    it "lists every genre, not only the first ones" do
      anime = anime_with(genres: %w[Action Drama Horror Thriller])

      expect(details_of(anime).genre_labels).to match_array(%w[Action Drama Horror Thriller])
    end
  end

  describe "#season_label" do
    it "joins the season and its year" do
      expect(details_of(anime_with(season: :fall, season_year: 2022)).season_label).to eq("Automne 2022")
    end

    it "keeps the year alone when the season is unknown" do
      expect(details_of(anime_with(season_year: 2022)).season_label).to eq("2022")
    end

    it "is empty when neither is known" do
      expect(details_of(anime_with).season_label).to be_nil
    end
  end

  describe "#status_label" do
    it "names the airing status" do
      expect(details_of(anime_with(airing_status: :releasing)).status_label).to eq("En cours de diffusion")
    end

    it "is empty when the status is unknown" do
      expect(details_of(anime_with).status_label).to be_nil
    end
  end

  describe "#score_label" do
    it "shows the average score out of 100" do
      expect(details_of(anime_with(average_score: 82)).score_label).to eq("82 / 100")
    end

    it "is empty when there is no score" do
      expect(details_of(anime_with).score_label).to be_nil
    end
  end

  describe "#keywords" do
    it "lists the keywords alphabetically" do
      anime = anime_with(keywords: [ "Surnaturel", "Démons", "Humour noir" ])

      expect(details_of(anime).keywords).to eq([ "Démons", "Humour noir", "Surnaturel" ])
    end

    it "keeps the twelve first" do
      anime = anime_with(keywords: (1..15).map { |index| format("Keyword %02d", index) })

      expect(details_of(anime).keywords.size).to eq(12)
      expect(details_of(anime).keywords.last).to eq("Keyword 12")
    end

    it "is empty without keywords" do
      expect(details_of(anime_with).keywords).to eq([])
    end
  end

  describe "#synopsis" do
    it "gives the description" do
      expect(details_of(anime_with(description: "Denji fuses with Pochita.")).synopsis).to eq("Denji fuses with Pochita.")
    end

    it "is empty when the description is blank" do
      expect(details_of(anime_with(description: "  ")).synopsis).to be_nil
    end
  end

  describe "#information" do
    it "lists what is known about the anime as label and value pairs" do
      anime = anime_with(format: :tv, episodes: 12, studio: "MAPPA", season: :fall, season_year: 2022,
                         airing_status: :finished, average_score: 82)

      expect(details_of(anime).information).to eq(
        [
          [ "Format", "Série" ], [ "Épisodes", "12" ], [ "Studio", "MAPPA" ],
          [ "Saison", "Automne 2022" ], [ "Statut", "Terminé" ], [ "Note moyenne", "82 / 100" ]
        ]
      )
    end

    it "leaves out what is unknown" do
      expect(details_of(anime_with(format: :movie)).information).to eq([ [ "Format", "Film" ] ])
    end

    it "leaves out the format when it is unknown" do
      details = described_class.new(build(:title, format: nil))

      expect(details.information.map(&:first)).not_to include(I18n.t("titles.information.format"))
    end
  end
end
