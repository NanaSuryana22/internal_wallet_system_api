require "uri"

module LatestStockPrice
  class Configuration
    ENDPOINT_ENV = {
      price: "RAPIDAPI_PRICE_PATH",
      prices: "RAPIDAPI_PRICES_PATH",
      price_all: "RAPIDAPI_PRICE_ALL_PATH"
    }.freeze
    SYMBOL_PARAMETER_ENV = {
      price: "RAPIDAPI_PRICE_SYMBOL_PARAM",
      prices: "RAPIDAPI_PRICES_SYMBOLS_PARAM"
    }.freeze

    attr_reader :api_key, :api_host, :base_url

    def initialize(environment = ENV)
      @environment = environment
      @api_key = required_value(environment, "RAPIDAPI_KEY")
      @api_host = required_value(environment, "RAPIDAPI_HOST")
      @base_url = required_value(environment, "RAPIDAPI_BASE_URL")
      validate_base_url
    end

    def endpoint(name)
      environment_variable = ENDPOINT_ENV.fetch(name)
      provider_value(environment_variable)
    end

    def symbol_parameter(operation)
      provider_value(SYMBOL_PARAMETER_ENV.fetch(operation))
    end

    def prices_separator
      value = @environment["RAPIDAPI_PRICES_SEPARATOR"]
      return value unless value.nil?

      raise Errors::ConfigurationError,
        "RAPIDAPI_PRICES_SEPARATOR is required; confirm the provider's expected symbol format (TODO)."
    end

    private

    def required_value(environment, name)
      value = environment[name]
      return value unless value.nil? || value.empty?

      raise Errors::ConfigurationError, "#{name} is required."
    end

    def provider_value(name)
      value = @environment[name]
      if value && !value.empty?
        validate_endpoint_path(name, value)
        return value
      end

      raise Errors::ConfigurationError,
        "#{name} is required; confirm it in the chosen RapidAPI provider documentation (TODO)."
    end

    def validate_base_url
      uri = URI.parse(base_url)
      valid = uri.is_a?(URI::HTTPS) && uri.host && uri.userinfo.nil? &&
        uri.query.nil? && uri.fragment.nil?
      return if valid

      raise Errors::ConfigurationError, "RAPIDAPI_BASE_URL must be an HTTPS URL without credentials or query parameters."
    rescue URI::InvalidURIError => error
      raise Errors::ConfigurationError, "RAPIDAPI_BASE_URL is invalid: #{error.message}"
    end

    def validate_endpoint_path(name, value)
      uri = URI.parse(value)
      valid = uri.scheme.nil? && uri.host.nil? && !uri.path.empty? &&
        uri.query.nil? && uri.fragment.nil?
      return if valid

      raise Errors::ConfigurationError, "#{name} must be a relative path from the RapidAPI base URL."
    rescue URI::InvalidURIError => error
      raise Errors::ConfigurationError, "#{name} is invalid: #{error.message}"
    end
  end
end
