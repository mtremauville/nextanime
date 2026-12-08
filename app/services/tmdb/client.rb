require "net/http"
require "json"

module Tmdb
  class Client
    BASE_URL = "https://api.themoviedb.org/3".freeze
    MEDIA_TYPES = %w[tv movie].freeze
    OPEN_TIMEOUT_SECONDS = 5
    READ_TIMEOUT_SECONDS = 15
    LANGUAGE = "fr-FR".freeze
    POPULARITY_ORDER = "popularity.desc".freeze
    RELEASE_ORDER = "primary_release_date.asc".freeze
    APPENDED_BLOCKS = {
      "movie" => %w[credits keywords videos watch/providers release_dates],
      "tv" => %w[credits keywords videos watch/providers content_ratings]
    }.freeze
    VIDEO_LANGUAGES = "fr,en,null".freeze
    NETWORK_ERRORS = [
      Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError
    ].freeze

    def initialize(token: Rails.application.credentials.dig(:tmdb, :read_access_token))
      @token = token
    end

    # The offers of a title, by country code (FR, US...).
    def watch_providers(media_type:, tmdb_id:)
      results("#{media_segment(media_type)}/#{Integer(tmdb_id)}/watch/providers")
    end

    # A page of the most popular titles, films or series.
    def discover(media_type:, page:)
      results(
        "discover/#{media_segment(media_type)}",
        language: LANGUAGE, include_adult: false, sort_by: POPULARITY_ORDER, page: Integer(page)
      )
    end

    # A page of the films released in a country between two dates, earliest release first.
    def discover_releases(from:, to:, country:, page:)
      results(
        "discover/movie",
        language: LANGUAGE, include_adult: false, sort_by: RELEASE_ORDER, page: Integer(page),
        region: country, "release_date.gte": from.to_date.iso8601, "release_date.lte": to.to_date.iso8601
      )
    end

    # The whole sheet of a film or a series, with its additional blocks, in one call.
    def details(media_type:, tmdb_id:)
      segment = media_segment(media_type)
      params = {
        language: LANGUAGE, append_to_response: APPENDED_BLOCKS.fetch(segment).join(","), include_video_language: VIDEO_LANGUAGES
      }

      get("#{segment}/#{Integer(tmdb_id)}", params).tap { |sheet| require_key(sheet, "id") }
    end

    # The genres of the films or of the series, with their TMDB id and their French name.
    def genres(media_type:)
      require_key(get("genre/#{media_segment(media_type)}/list", language: LANGUAGE), "genres")
    end

    private

    def results(path, params = {})
      require_key(get(path, params), "results")
    end

    def require_key(body, key)
      body.fetch(key)
    rescue KeyError => error
      raise ResponseError, "TMDB sent an unexpected response: #{error.message}"
    end

    def media_segment(media_type)
      segment = media_type.to_s
      raise ArgumentError, "Unknown media type: #{media_type.inspect}" unless MEDIA_TYPES.include?(segment)

      segment
    end

    def get(path, params)
      response = perform(uri_for(path, params))
      ensure_success!(response)
      parse(response)
    end

    def uri_for(path, params)
      URI("#{BASE_URL}/#{path}").tap { |uri| uri.query = URI.encode_www_form(params) unless params.empty? }
    end

    def perform(uri)
      request = Net::HTTP::Get.new(uri, headers)

      Net::HTTP.start(
        uri.host, uri.port,
        use_ssl: true,
        open_timeout: OPEN_TIMEOUT_SECONDS,
        read_timeout: READ_TIMEOUT_SECONDS
      ) { |http| http.request(request) }
    rescue *NETWORK_ERRORS => error
      raise ConnectionError, "Could not reach TMDB: #{error.message}"
    end

    def headers
      { "Authorization" => "Bearer #{@token}", "Accept" => "application/json" }
    end

    def ensure_success!(response)
      return if response.is_a?(Net::HTTPSuccess)

      if response.code.to_i == RateLimitedError::STATUS
        raise RateLimitedError.new(retry_after: Integer(response["Retry-After"], exception: false))
      end

      raise ResponseError.new("TMDB answered HTTP #{response.code}", status: response.code.to_i)
    end

    def parse(response)
      JSON.parse(response.body)
    rescue JSON::ParserError
      raise ResponseError.new("TMDB sent an unreadable response", status: response.code.to_i)
    end
  end
end
