module WalletOperations
  module Amount
    MAXIMUM = BigDecimal("1e18")

    def self.normalize(value)
      amount = BigDecimal(value.to_s, exception: false)
      valid = amount && amount.finite? && amount.positive? &&
        amount.round(2) == amount && amount < MAXIMUM

      raise ArgumentError, "Amount must be positive with at most 2 decimal places." unless valid

      amount
    end
  end
end
