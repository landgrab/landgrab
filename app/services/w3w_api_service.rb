# frozen_string_literal: true

class W3wApiService
  # What3Words refused the request (e.g. unrecognised words, or a problem with our API key)
  class Error < StandardError; end

  class << self
    def convert_to_coordinates(w3w)
      resp = api_get('convert-to-coordinates', words: w3w)
      JSON.parse(resp.body)
    end

    # As convert_to_coordinates, but raises Error instead of returning a refusal
    def convert_to_coordinates!(w3w)
      response = convert_to_coordinates(w3w)
      raise Error, response.dig('error', 'message') if response['error']

      response
    end

    def convert_to_w3w(coords)
      resp = api_get('convert-to-3wa', coordinates: coords)
      JSON.parse(resp.body)
    end

    # As convert_to_w3w, but raises Error instead of returning a refusal
    def convert_to_w3w!(coords)
      response = convert_to_w3w(coords)
      raise Error, response.dig('error', 'message') if response['error']

      response
    end

    def api_base_url
      'https://api.what3words.com/v3/'
    end

    def api_get(path, query = {})
      uri = URI.parse(api_base_url + path)
      uri.query = query.to_query
      https = Net::HTTP.new(uri.host, uri.port)
      https.use_ssl = true
      req = Net::HTTP::Get.new(
        uri.request_uri,
        'Content-Type' => 'application/json',
        'X-Api-Key' => api_key
      )
      https.request(req)
    end

    def api_key
      ENV.fetch('WHAT3WORDS_API_KEY')
    end
  end
end
