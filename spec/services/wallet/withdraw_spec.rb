require "rails_helper"

RSpec.describe WalletOperations::Withdraw do
  let(:wallet) do
    User.create!(name: "Withdrawer", email: "withdrawer@example.com", password: "password123").wallet
  end

  before do
    Credit.create!(target_wallet: wallet, amount: "100.00")
  end

  it "creates a debit and updates the derived balance" do
    transaction = described_class.call(wallet: wallet, amount: "35.25")

    expect(transaction).to be_a(Debit)
    expect(wallet.reload.balance).to eq(BigDecimal("64.75"))
  end

  it "rejects a withdrawal that would overdraw the wallet" do
    expect {
      described_class.call(wallet: wallet, amount: "100.01")
    }.to raise_error(WalletOperations::Errors::InsufficientBalance)

    expect(wallet.reload.balance).to eq(BigDecimal("100.00"))
  end

  it "does not apply the same reference more than once" do
    first = described_class.call(wallet: wallet, amount: "25.00", reference: "withdrawal-1")
    second = described_class.call(wallet: wallet, amount: "25.00", reference: "withdrawal-1")

    expect(second).to eq(first)
    expect(wallet.reload.balance).to eq(BigDecimal("75.00"))
  end
end
