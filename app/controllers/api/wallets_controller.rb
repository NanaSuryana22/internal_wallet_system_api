
module Api
  class WalletsController < ApplicationController
    include Authentication

    def show
      wallet = current_user.wallet

      return render_api_error(
        code: "wallet_not_found",
        message: "Wallet not found.",
        status: :not_found
      ) unless wallet

      render json: {
        id: wallet.id,
        balance: decimal_string(wallet.balance)
      }, status: :ok
    end
  end
end
