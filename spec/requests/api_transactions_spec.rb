require "rails_helper"

RSpec.describe "API transactions", type: :request do
  let!(:user) do
    User.create!(name: "API User", email: "api-user@example.com", password: "password123")
  end
  let!(:recipient) do
    User.create!(name: "Recipient", email: "recipient@example.com", password: "password123")
  end

  before do
    Credit.create!(target_wallet: user.wallet, amount: "100.00")
    post "/login", params: { email: user.email, password: "password123" }, as: :json
  end

  it "withdraws only from the authenticated user's wallet" do
    post "/api/wallet/transactions", params: {
      operation: "withdraw",
      amount: "25.00",
      source_wallet_id: recipient.wallet.id
    }, as: :json

    expect(response).to have_http_status(:created)
    transaction = JSON.parse(response.body).fetch("transaction")
    expect(transaction.fetch("amount")).to eq("25.00")
    expect(transaction.fetch("source_wallet_id")).to eq(user.wallet.id)
    expect(user.wallet.reload.balance).to eq(BigDecimal("75.00"))
    expect(recipient.wallet.reload.balance).to eq(BigDecimal("0"))
  end

  it "transfers to a recipient without exposing their wallet balance" do
    post "/api/wallet/transactions", params: {
      operation: "transfer",
      amount: "10.00",
      target_wallet_id: recipient.wallet.id,
      source_wallet_id: recipient.wallet.id
    }, as: :json

    expect(response).to have_http_status(:created)
    expect(JSON.parse(response.body).dig("transaction", "source_wallet_id")).to eq(user.wallet.id)
    expect(user.wallet.reload.balance).to eq(BigDecimal("90.00"))
    expect(recipient.wallet.reload.balance).to eq(BigDecimal("10.00"))
  end

  it "denies deposit without the system deposit token" do
    post "/api/wallet/transactions", params: {
      operation: "deposit",
      amount: "5.00"
    }, as: :json

    expect(response).to have_http_status(:forbidden)
    expect(user.wallet.reload.balance).to eq(BigDecimal("100.00"))
  end

  it "accepts deposit only with the configured system token" do
    previous_token = ENV["WALLET_DEPOSIT_TOKEN"]
    ENV["WALLET_DEPOSIT_TOKEN"] = "test-deposit-token"

    post "/api/wallet/transactions",
      params: { operation: "deposit", amount: "5.00" },
      headers: { "X-Wallet-Deposit-Token" => "test-deposit-token" },
      as: :json

    expect(response).to have_http_status(:created)
    expect(user.wallet.reload.balance).to eq(BigDecimal("105.00"))
  ensure
    ENV["WALLET_DEPOSIT_TOKEN"] = previous_token
  end

  it "limits transaction history to the authenticated user's wallet" do
    Credit.create!(target_wallet: recipient.wallet, amount: "7.00", reference: "recipient-credit")

    get "/api/wallet/transactions"

    expect(response).to have_http_status(:ok)
    transactions = JSON.parse(response.body)
    references = transactions.map { |transaction| transaction["reference"] }
    expect(references).not_to include("recipient-credit")
    expect(transactions.first.fetch("amount")).to eq("100.00")
  end

  it "returns a conflict when an idempotency reference is reused for different details" do
    request_params = {
      operation: "withdraw",
      amount: "5.00",
      reference: "api-withdraw-1"
    }

    post "/api/wallet/transactions", params: request_params, as: :json
    post "/api/wallet/transactions", params: request_params.merge(amount: "6.00"), as: :json

    expect(response).to have_http_status(:conflict)
    expect(JSON.parse(response.body).dig("error", "code")).to eq("idempotency_conflict")
  end
end
