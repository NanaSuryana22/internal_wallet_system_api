require "net/http"
require "json"
require "uri"

module LatestStockPrice
  class Client
    def initialize(configuration: Configuration.new)
      @configuration = configuration
    end

    def price(symbol)
      symbol = symbol.to_s.strip
      raise ArgumentError, "Symbol is required." if symbol.empty?

      parameter = @configuration.symbol_parameter(:price)
      get(@configuration.endpoint(:price), parameter => symbol)
    end

    def prices(symbols)
      symbols = Array(symbols).map { |symbol| symbol.to_s.strip }
      raise ArgumentError, "At least one symbol is required." if symbols.empty? || symbols.any?(&:empty?)

      parameter = @configuration.symbol_parameter(:prices)
      get(@configuration.endpoint(:prices), parameter => symbols.join(@configuration.prices_separator))
    end

    def price_all
      get(@configuration.endpoint(:price_all))
    end

    private

    def get(endpoint, params = {})
      uri = URI.join(@configuration.base_url, endpoint)
      uri.query = URI.encode_www_form(params) if params.any?

      request = Net::HTTP::Get.new(uri)

      request["X-RapidAPI-Key"] = @configuration.api_key
      request["X-RapidAPI-Host"] = @configuration.api_host

      response = Net::HTTP.start(
        uri.hostname,
        uri.port,
        use_ssl: uri.scheme == "https",
        open_timeout: 5,
        read_timeout: 15
      ) do |http|
        http.request(request)
      end

      unless response.is_a?(Net::HTTPSuccess)
        if [ 401, 403 ].include?(response.code.to_i)
          raise Errors::AuthenticationError, "RapidAPI authentication failed (HTTP #{response.code})."
        end

        raise Errors::RequestError, "RapidAPI request failed (HTTP #{response.code})."
      end

      JSON.parse(response.body)
    rescue JSON::ParserError => error
      raise Errors::ResponseError, "RapidAPI returned invalid JSON: #{error.message}"
    rescue Net::HTTPError, Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError => error
      raise Errors::RequestError, "RapidAPI request failed: #{error.message}", cause: error
    end
  end
end
