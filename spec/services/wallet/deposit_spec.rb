require "rails_helper"

RSpec.describe WalletOperations::Deposit do
  let(:wallet) do
    User.create!(name: "Depositor", email: "depositor@example.com", password: "password123").wallet
  end

  it "creates a credit and updates the derived balance" do
    transaction = described_class.call(wallet: wallet, amount: "125.50")

    expect(transaction).to be_a(Credit)
    expect(wallet.reload.balance).to eq(BigDecimal("125.50"))
  end

  it "returns the original transaction for a matching reference" do
    first = described_class.call(wallet: wallet, amount: "50.00", reference: "deposit-1")
    second = described_class.call(wallet: wallet, amount: "50.00", reference: "deposit-1")

    expect(second).to eq(first)
    expect(wallet.reload.balance).to eq(BigDecimal("50.00"))
  end
end
