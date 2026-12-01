require "rails_helper"

RSpec.describe Tmdb::Client do
  subject(:client) { described_class.new(token: "test-token") }

  let(:base_url) { "https://api.themoviedb.org/3" }

  def json_response(fixture)
    { status: 200, body: file_fixture("tmdb/#{fixture}").read, headers: { "Content-Type" => "application/json" } }
  end

  shared_examples "a call that handles the TMDB failures" do
    it "raises a connection error when TMDB cannot be reached" do
      stub_request(:get, url).to_timeout

      expect { perform.call }.to raise_error(Tmdb::ConnectionError, /Could not reach TMDB/)
    end

    it "raises a response error with the status of an HTTP failure" do
      stub_request(:get, url).to_return(status: 500)

      expect { perform.call }.to raise_error(Tmdb::ResponseError) { |error| expect(error.status).to eq(500) }
    end

    it "raises a rate limited error with the delay asked by TMDB" do
      stub_request(:get, url).to_return(status: 429, headers: { "Retry-After" => "7" })

      expect { perform.call }.to raise_error(Tmdb::RateLimitedError) { |error| expect(error.retry_after).to eq(7) }
    end

    it "raises a rate limited error without delay when TMDB gives none" do
      stub_request(:get, url).to_return(status: 429)

      expect { perform.call }.to raise_error(Tmdb::RateLimitedError) { |error| expect(error.retry_after).to be_nil }
    end

    it "raises a response error when the answer is not JSON" do
      stub_request(:get, url).to_return(status: 200, body: "<html>oops</html>")

      expect { perform.call }.to raise_error(Tmdb::ResponseError, /unreadable/)
    end

    it "raises a response error when the answer has no results" do
      stub_request(:get, url).to_return(status: 200, body: "{}")

      expect { perform.call }.to raise_error(Tmdb::ResponseError, /unexpected/)
    end
  end

  describe "#search" do
    let(:url) { %r{api\.themoviedb\.org/3/search/} }
    let(:perform) { -> { client.search(media_type: :tv, query: "Frieren") } }

    before do
      stub_request(:get, "#{base_url}/search/tv").with(query: hash_including({})).to_return(json_response("search_tv.json"))
      stub_request(:get, "#{base_url}/search/movie").with(query: hash_including({})).to_return(json_response("search_movie.json"))
    end

    it "searches the series on the tv endpoint with the query" do
      client.search(media_type: :tv, query: "Sousou no Frieren")

      expect(WebMock).to have_requested(:get, "#{base_url}/search/tv").with(query: hash_including("query" => "Sousou no Frieren"))
    end

    it "searches the films on the movie endpoint" do
      client.search(media_type: :movie, query: "Spirited Away")

      expect(WebMock).to have_requested(:get, "#{base_url}/search/movie").with(query: hash_including("query" => "Spirited Away"))
    end

    it "keeps the Japanese characters of a title" do
      client.search(media_type: :tv, query: "葬送のフリーレン")

      expect(WebMock).to have_requested(:get, "#{base_url}/search/tv").with(query: hash_including("query" => "葬送のフリーレン"))
    end

    it "leaves the adult content out" do
      client.search(media_type: :tv, query: "Frieren")

      expect(WebMock).to have_requested(:get, "#{base_url}/search/tv").with(query: hash_including("include_adult" => "false"))
    end

    it "authenticates with the bearer token" do
      client.search(media_type: :tv, query: "Frieren")

      expect(WebMock).to have_requested(:get, "#{base_url}/search/tv")
        .with(query: hash_including({}), headers: { "Authorization" => "Bearer test-token" })
    end

    it "returns the raw results" do
      expect(client.search(media_type: :tv, query: "Frieren").pluck("id")).to eq([ 209_867, 1 ])
    end

    it "refuses a media type that TMDB does not know" do
      expect { client.search(media_type: :game, query: "Frieren") }.to raise_error(ArgumentError, /media type/)
    end

    it_behaves_like "a call that handles the TMDB failures"
  end

  describe "#watch_providers" do
    let(:url) { "#{base_url}/tv/209867/watch/providers" }
    let(:perform) { -> { client.watch_providers(media_type: :tv, tmdb_id: 209_867) } }

    before { stub_request(:get, url).to_return(json_response("watch_providers.json")) }

    it "asks for the providers of the title" do
      client.watch_providers(media_type: :tv, tmdb_id: 209_867)

      expect(WebMock).to have_requested(:get, url).with(headers: { "Authorization" => "Bearer test-token" })
    end

    it "uses the movie endpoint for a film" do
      stub_request(:get, "#{base_url}/movie/129/watch/providers").to_return(json_response("watch_providers.json"))

      client.watch_providers(media_type: :movie, tmdb_id: 129)

      expect(WebMock).to have_requested(:get, "#{base_url}/movie/129/watch/providers")
    end

    it "returns the offers by country" do
      providers = client.watch_providers(media_type: :tv, tmdb_id: 209_867)

      expect(providers.keys).to contain_exactly("FR", "US")
      expect(providers.dig("FR", "flatrate").pluck("provider_name")).to eq(%w[Crunchyroll ADN])
    end

    it_behaves_like "a call that handles the TMDB failures"
  end

  describe "#discover" do
    let(:url) { %r{api\.themoviedb\.org/3/discover/} }
    let(:perform) { -> { client.discover(media_type: :movie, page: 1) } }

    before do
      stub_request(:get, "#{base_url}/discover/movie").with(query: hash_including({})).to_return(json_response("discover_movie.json"))
      stub_request(:get, "#{base_url}/discover/tv").with(query: hash_including({})).to_return(json_response("discover_tv.json"))
    end

    it "lists the films on the movie endpoint, most popular first" do
      client.discover(media_type: :movie, page: 1)

      expect(WebMock).to have_requested(:get, "#{base_url}/discover/movie").with(query: hash_including("sort_by" => "popularity.desc"))
    end

    it "lists the series on the tv endpoint" do
      client.discover(media_type: :tv, page: 1)

      expect(WebMock).to have_requested(:get, "#{base_url}/discover/tv").with(query: hash_including("page" => "1"))
    end

    it "asks for the page given" do
      client.discover(media_type: :movie, page: 3)

      expect(WebMock).to have_requested(:get, "#{base_url}/discover/movie").with(query: hash_including("page" => "3"))
    end

    it "asks for French texts" do
      client.discover(media_type: :movie, page: 1)

      expect(WebMock).to have_requested(:get, "#{base_url}/discover/movie").with(query: hash_including("language" => "fr-FR"))
    end

    it "leaves the adult titles out" do
      client.discover(media_type: :movie, page: 1)

      expect(WebMock).to have_requested(:get, "#{base_url}/discover/movie").with(query: hash_including("include_adult" => "false"))
    end

    it "returns the results of the page" do
      results = client.discover(media_type: :movie, page: 1)

      expect(results.map { |result| result["id"] }).to eq([ 129, 603 ])
    end

    it "refuses an unknown media type" do
      expect { client.discover(media_type: :book, page: 1) }.to raise_error(ArgumentError, /Unknown media type/)
    end

    it_behaves_like "a call that handles the TMDB failures"
  end

  describe "#details" do
    let(:url) { %r{api\.themoviedb\.org/3/movie/603} }
    let(:perform) { -> { client.details(media_type: :movie, tmdb_id: 603) } }

    before do
      stub_request(:get, "#{base_url}/movie/603").with(query: hash_including({})).to_return(json_response("details_movie.json"))
      stub_request(:get, "#{base_url}/tv/209867").with(query: hash_including({})).to_return(json_response("details_tv.json"))
    end

    it "reads a film on the movie endpoint with its additional blocks" do
      client.details(media_type: :movie, tmdb_id: 603)

      expect(WebMock).to have_requested(:get, "#{base_url}/movie/603")
        .with(query: hash_including("append_to_response" => "credits,keywords,videos,watch/providers,release_dates"))
    end

    it "reads a series on the tv endpoint with its additional blocks" do
      client.details(media_type: :tv, tmdb_id: 209_867)

      expect(WebMock).to have_requested(:get, "#{base_url}/tv/209867")
        .with(query: hash_including("append_to_response" => "credits,keywords,videos,watch/providers,content_ratings"))
    end

    it "asks for French texts" do
      client.details(media_type: :movie, tmdb_id: 603)

      expect(WebMock).to have_requested(:get, "#{base_url}/movie/603").with(query: hash_including("language" => "fr-FR"))
    end

    it "keeps the trailers in French, English and without language" do
      client.details(media_type: :movie, tmdb_id: 603)

      expect(WebMock).to have_requested(:get, "#{base_url}/movie/603").with(query: hash_including("include_video_language" => "fr,en,null"))
    end

    it "returns the whole sheet of the title" do
      sheet = client.details(media_type: :movie, tmdb_id: 603)

      expect(sheet).to include("id" => 603, "title" => "Matrix", "runtime" => 136)
      expect(sheet.dig("credits", "cast").first["name"]).to eq("Keanu Reeves")
    end

    it "refuses an unknown media type" do
      expect { client.details(media_type: :book, tmdb_id: 1) }.to raise_error(ArgumentError, /Unknown media type/)
    end

    it "refuses an id that is not a number" do
      expect { client.details(media_type: :movie, tmdb_id: "603/credits") }.to raise_error(ArgumentError)
    end

    it_behaves_like "a call that handles the TMDB failures"
  end

  describe "#genres" do
    let(:url) { %r{api\.themoviedb\.org/3/genre/} }
    let(:perform) { -> { client.genres(media_type: :movie) } }

    before do
      stub_request(:get, "#{base_url}/genre/movie/list").with(query: hash_including({})).to_return(json_response("genres_movie.json"))
      stub_request(:get, "#{base_url}/genre/tv/list").with(query: hash_including({})).to_return(json_response("genres_tv.json"))
    end

    it "lists the genres of the films on the movie endpoint" do
      client.genres(media_type: :movie)

      expect(WebMock).to have_requested(:get, "#{base_url}/genre/movie/list").with(query: hash_including("language" => "fr-FR"))
    end

    it "lists the genres of the series on the tv endpoint" do
      client.genres(media_type: :tv)

      expect(WebMock).to have_requested(:get, "#{base_url}/genre/tv/list").with(query: hash_including("language" => "fr-FR"))
    end

    it "returns the genres with their id and name" do
      genres = client.genres(media_type: :tv)

      expect(genres).to include({ "id" => 16, "name" => "Animation" }, { "id" => 10_765, "name" => "Sci-Fi & Fantasy" })
    end

    it "refuses an unknown media type" do
      expect { client.genres(media_type: :book) }.to raise_error(ArgumentError, /Unknown media type/)
    end

    it_behaves_like "a call that handles the TMDB failures"
  end
end
