require "rails_helper"

RSpec.describe "API wallets", type: :request do
  let!(:user) do
    User.create!(name: "Wallet User", email: "wallet-api@example.com", password: "password123")
  end

  it "requires authentication" do
    get "/api/wallet"

    expect(response).to have_http_status(:unauthorized)
    expect(JSON.parse(response.body).dig("error", "code")).to eq("unauthorized")
  end

  it "returns only the authenticated user's wallet and its derived balance" do
    Credit.create!(target_wallet: user.wallet, amount: "12.50")
    post "/login", params: { email: user.email, password: "password123" }, as: :json

    get "/api/wallet"

    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body)).to eq(
      "id" => user.wallet.id,
      "balance" => "12.50"
    )
  end
end
