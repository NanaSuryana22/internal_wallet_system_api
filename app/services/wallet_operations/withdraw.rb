module WalletOperations
  class Withdraw
    def self.call(wallet:, amount:, reference: nil)
      amount = Amount.normalize(amount)
      reference = reference.presence

      ActiveRecord::Base.transaction do
        wallet.lock!

        existing = Idempotency.find_existing!(
          reference: reference,
          transaction_type: ::Debit,
          source_wallet: wallet,
          target_wallet: nil,
          amount: amount
        )
        next existing if existing

        raise Errors::InsufficientBalance, "Insufficient balance." if wallet.balance < amount

        ::Debit.create!(
          source_wallet: wallet,
          amount: amount,
          reference: reference
        )
      end
    rescue ActiveRecord::RecordNotUnique => error
      Idempotency.find_existing!(
        reference: reference,
        transaction_type: ::Debit,
        source_wallet: wallet,
        target_wallet: nil,
        amount: amount
      ) || raise(error)
    rescue ActiveRecord::RecordInvalid => error
      Idempotency.resolve_validation_conflict!(
        error,
        reference: reference,
        transaction_type: ::Debit,
        source_wallet: wallet,
        target_wallet: nil,
        amount: amount
      )
    end
  end
end
