module WalletOperations
  module Idempotency
    def self.find_existing!(reference:, transaction_type:, source_wallet:, target_wallet:, amount:)
      return if reference.blank?

      transaction = ::WalletTransaction.find_by(reference: reference)
      return unless transaction

      matches = transaction.is_a?(transaction_type) &&
        transaction.source_wallet_id == source_wallet&.id &&
        transaction.target_wallet_id == target_wallet&.id &&
        transaction.amount == amount

      return transaction if matches

      raise Errors::IdempotencyConflict, "Reference has already been used for a different transaction."
    end

    def self.resolve_validation_conflict!(error, **transaction_details)
      raise error unless error.record.errors.added?(:reference, :taken)

      find_existing!(**transaction_details) || raise(error)
    end
  end
end
