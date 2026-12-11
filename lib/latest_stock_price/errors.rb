module LatestStockPrice
  module Errors
    class Error < StandardError
    end

    class ConfigurationError < Error
    end

    class AuthenticationError < Error
    end

    class RequestError < Error
    end

    class ResponseError < Error
    end
  end
end
