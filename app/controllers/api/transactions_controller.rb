
module Api
  class TransactionsController < ApplicationController
    include Authentication

    def index
      wallet = current_user.wallet
      return render_wallet_not_found unless wallet

      transactions = WalletTransaction
        .where(source_wallet_id: wallet.id)
        .or(
          WalletTransaction.where(target_wallet_id: wallet.id)
        )
        .order(created_at: :desc)

      transaction_data = transactions.map do |transaction|
        transaction_json(transaction).merge(
          description: transaction.description,
          created_at: transaction.created_at
        )
      end
      render json: transaction_data, status: :ok
    end

    def create
      wallet = current_user.wallet
      return render_wallet_not_found unless wallet

      amount = params.require(:amount)
      reference = params[:reference]

      transaction = case params.require(:operation)
      when "withdraw"
                      WalletOperations::Withdraw.call(
                        wallet: wallet,
                        amount: amount,
                        reference: reference
                      )

      when "transfer"
                      target = Wallet.find(
                        params.require(:target_wallet_id)
                      )

                      WalletOperations::Transfer.call(
                        from: wallet,
                        to: target,
                        amount: amount,
                        reference: reference
                      )

      when "deposit"
                      unless deposit_authorized?
                        return render_api_error(
                          code: "deposit_forbidden",
                          message: "Deposit authorization is not configured or invalid.",
                          status: :forbidden
                        )
                      end

                      WalletOperations::Deposit.call(
                        wallet: wallet,
                        amount: amount,
                        reference: reference
                      )

      else
                      raise ArgumentError, "Unsupported transaction operation."
      end

      render json: {
        message: "Transaction successful",
        transaction: transaction_json(transaction)
      }, status: :created

    rescue ActiveRecord::RecordNotFound
      render_api_error(
        code: "wallet_not_found",
        message: "Wallet not found.",
        status: :not_found
      )

    rescue ActiveRecord::RecordInvalid => e
      render_api_error(
        code: "validation_failed",
        message: "Transaction is invalid.",
        status: :unprocessable_entity,
        details: e.record.errors.full_messages
      )

    rescue ActionController::ParameterMissing => e
      render_api_error(
        code: "missing_parameter",
        message: e.message,
        status: :bad_request
      )

    rescue WalletOperations::Errors::InsufficientBalance => e
      render_api_error(
        code: "insufficient_balance",
        message: e.message,
        status: :unprocessable_entity
      )

    rescue WalletOperations::Errors::IdempotencyConflict => e
      render_api_error(
        code: "idempotency_conflict",
        message: e.message,
        status: :conflict
      )

    rescue ArgumentError => e
      render_api_error(
        code: "invalid_transaction",
        message: e.message,
        status: :unprocessable_entity
      )
    end

    private

    def deposit_authorized?
      expected = ENV["WALLET_DEPOSIT_TOKEN"].to_s
      provided = request.headers["X-Wallet-Deposit-Token"].to_s
      return false if expected.empty? || provided.empty?
      return false unless expected.bytesize == provided.bytesize

      ActiveSupport::SecurityUtils.secure_compare(expected, provided)
    end

    def render_wallet_not_found
      render_api_error(
        code: "wallet_not_found",
        message: "Wallet not found.",
        status: :not_found
      )
    end

    def transaction_json(transaction)
      {
        id: transaction.id,
        type: transaction.type,
        amount: decimal_string(transaction.amount),
        source_wallet_id: transaction.source_wallet_id,
        target_wallet_id: transaction.target_wallet_id,
        reference: transaction.reference
      }
    end
  end
end
