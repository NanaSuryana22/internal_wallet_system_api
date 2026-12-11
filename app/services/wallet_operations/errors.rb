module WalletOperations
  module Errors
    class Error < StandardError
    end

    class InsufficientBalance < Error
    end

    class IdempotencyConflict < Error
    end
  end
end
