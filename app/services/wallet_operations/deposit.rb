module WalletOperations
  class Deposit
    def self.call(wallet:, amount:, reference: nil)
      amount = Amount.normalize(amount)
      reference = reference.presence

      ActiveRecord::Base.transaction do
        wallet.lock!

        existing = Idempotency.find_existing!(
          reference: reference,
          transaction_type: ::Credit,
          source_wallet: nil,
          target_wallet: wallet,
          amount: amount
        )
        next existing if existing

        ::Credit.create!(
          target_wallet: wallet,
          amount: amount,
          reference: reference
        )
      end
    rescue ActiveRecord::RecordNotUnique => error
      Idempotency.find_existing!(
        reference: reference,
        transaction_type: ::Credit,
        source_wallet: nil,
        target_wallet: wallet,
        amount: amount
      ) || raise(error)
    rescue ActiveRecord::RecordInvalid => error
      Idempotency.resolve_validation_conflict!(
        error,
        reference: reference,
        transaction_type: ::Credit,
        source_wallet: nil,
        target_wallet: wallet,
        amount: amount
      )
    end
  end
end
