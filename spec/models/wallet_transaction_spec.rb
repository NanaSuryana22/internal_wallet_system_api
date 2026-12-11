require 'rails_helper'

RSpec.describe WalletTransaction, type: :model do
  let(:source_wallet) do
    User.create!(name: "Source", email: "source@example.com", password: "password123").wallet
  end
  let(:target_wallet) do
    User.create!(name: "Target", email: "target@example.com", password: "password123").wallet
  end

  it "accepts a positive amount with at most two decimal places" do
    transaction = Credit.new(target_wallet: target_wallet, amount: "12.34")

    expect(transaction).to be_valid
  end

  it "rejects invalid amount precision, non-positive values, and overflow" do
    [ "0", "-1", "1.001", "invalid", "1000000000000000000" ].each do |amount|
      transaction = Credit.new(target_wallet: target_wallet, amount: amount)

      expect(transaction).not_to be_valid, "expected #{amount.inspect} to be invalid"
    end
  end

  it "requires credits to have only a target wallet" do
    expect(Credit.new(amount: 1)).not_to be_valid
    expect(Credit.new(source_wallet: source_wallet, target_wallet: target_wallet, amount: 1)).not_to be_valid
  end

  it "requires debits to have only a source wallet" do
    expect(Debit.new(amount: 1)).not_to be_valid
    expect(Debit.new(source_wallet: source_wallet, target_wallet: target_wallet, amount: 1)).not_to be_valid
    expect(Debit.new(source_wallet: source_wallet, amount: 1)).to be_valid
  end

  it "requires transfers to have distinct source and target wallets" do
    expect(Transfer.new(source_wallet: source_wallet, amount: 1)).not_to be_valid
    expect(Transfer.new(source_wallet: source_wallet, target_wallet: source_wallet, amount: 1)).not_to be_valid
    expect(Transfer.new(source_wallet: source_wallet, target_wallet: target_wallet, amount: 1)).to be_valid
  end
end
