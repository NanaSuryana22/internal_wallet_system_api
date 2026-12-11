require 'rails_helper'

RSpec.describe Stock, type: :model do
  it "normalizes the symbol and creates one wallet" do
    stock = described_class.create!(symbol: " acme ", name: "Acme Inc.")

    expect(stock.symbol).to eq("ACME")
    expect(stock.wallet).to be_persisted
    expect(stock.wallet.owner).to eq(stock)
  end

  it "requires a symbol and name" do
    expect(described_class.new).not_to be_valid
  end
end
