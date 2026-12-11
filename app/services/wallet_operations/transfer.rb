module WalletOperations
  class Transfer
    def self.call(from:, to:, amount:, reference: nil)
      amount = Amount.normalize(amount)
      reference = reference.presence

      raise ArgumentError, "Same wallet." if from == to

      ActiveRecord::Base.transaction do
        [ from, to ].sort_by(&:id).each(&:lock!)

        existing = Idempotency.find_existing!(
          reference: reference,
          transaction_type: ::Transfer,
          source_wallet: from,
          target_wallet: to,
          amount: amount
        )
        next existing if existing

        raise Errors::InsufficientBalance, "Insufficient balance." if from.balance < amount

        ::Transfer.create!(
          source_wallet: from,
          target_wallet: to,
          amount: amount,
          reference: reference
        )
      end
    rescue ActiveRecord::RecordNotUnique => error
      Idempotency.find_existing!(
        reference: reference,
        transaction_type: ::Transfer,
        source_wallet: from,
        target_wallet: to,
        amount: amount
      ) || raise(error)
    rescue ActiveRecord::RecordInvalid => error
      Idempotency.resolve_validation_conflict!(
        error,
        reference: reference,
        transaction_type: ::Transfer,
        source_wallet: from,
        target_wallet: to,
        amount: amount
      )
    end
  end
end
