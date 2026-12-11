
require "rails_helper"

RSpec.describe WalletOperations::Transfer do
  let(:sender) do
    User.create!(
      name: "Sender",
      email: "sender@example.com",
      password: "password123"
    )
  end

  let(:receiver) do
    User.create!(
      name: "Receiver",
      email: "receiver@example.com",
      password: "password123"
    )
  end

  let(:sender_wallet) do
    sender.wallet
  end

  let(:receiver_wallet) do
    receiver.wallet
  end

  before do
    Credit.create!(
      target_wallet: sender_wallet,
      amount: 1_000_000
    )
  end

  describe ".call" do
    it "transfers money successfully" do
      described_class.call(
        from: sender_wallet,
        to: receiver_wallet,
        amount: 300_000
      )

      expect(sender_wallet.reload.balance).to eq(700_000)
      expect(receiver_wallet.reload.balance).to eq(300_000)
    end

    it "does not allow insufficient balance" do
      expect {
        described_class.call(
          from: sender_wallet,
          to: receiver_wallet,
          amount: 2_000_000
        )
      }.to raise_error(WalletOperations::Errors::InsufficientBalance, "Insufficient balance.")

      expect(sender_wallet.reload.balance).to eq(1_000_000)
      expect(receiver_wallet.reload.balance).to eq(0)
    end

    it "does not allow transferring to the same wallet" do
      expect {
        described_class.call(
          from: sender_wallet,
          to: sender_wallet,
          amount: 100_000
        )
      }.to raise_error(ArgumentError, "Same wallet.")
    end

    it "does not apply the same reference more than once" do
      first = described_class.call(
        from: sender_wallet,
        to: receiver_wallet,
        amount: 300_000,
        reference: "transfer-once"
      )
      second = described_class.call(
        from: sender_wallet,
        to: receiver_wallet,
        amount: 300_000,
        reference: "transfer-once"
      )

      expect(second).to eq(first)
      expect(sender_wallet.reload.balance).to eq(700_000)
      expect(receiver_wallet.reload.balance).to eq(300_000)
    end

    it "rejects a reused reference with different transaction details" do
      described_class.call(
        from: sender_wallet,
        to: receiver_wallet,
        amount: 300_000,
        reference: "transfer-once"
      )

      expect {
        described_class.call(
          from: sender_wallet,
          to: receiver_wallet,
          amount: 200_000,
          reference: "transfer-once"
        )
      }.to raise_error(WalletOperations::Errors::IdempotencyConflict)
    end

    it "rejects amounts with more precision than the ledger supports" do
      expect {
        described_class.call(from: sender_wallet, to: receiver_wallet, amount: "1.001")
      }.to raise_error(ArgumentError, /2 decimal places/)
    end
  end
end
