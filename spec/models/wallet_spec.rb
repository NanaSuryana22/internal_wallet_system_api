
require "rails_helper"

RSpec.describe Wallet, type: :model do
  describe "associations" do
    it "belongs to an owner" do
      association = described_class.reflect_on_association(:owner)

      expect(association.macro).to eq(:belongs_to)
      expect(association.options[:polymorphic]).to be true
    end
  end

  describe "#balance" do
    let(:user) do
      User.create!(
        name: "Test User",
        email: "test@example.com",
        password: "password123"
      )
    end

    let(:wallet) do
      user.wallet
    end

    it "calculates balance from transactions" do
      Credit.create!(
        target_wallet: wallet,
        amount: 1_000_000
      )

      Debit.create!(
        source_wallet: wallet,
        amount: 200_000
      )

      expect(wallet.balance).to eq(800_000)
    end

    it "does not allow more than one wallet per owner" do
      expect(Wallet.new(owner: user)).not_to be_valid
    end
  end
end
