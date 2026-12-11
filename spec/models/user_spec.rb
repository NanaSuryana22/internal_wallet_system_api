require 'rails_helper'

RSpec.describe User, type: :model do
  subject(:user) do
    described_class.new(
      name: "Test User",
      email: "  User@Example.com ",
      password: "password123"
    )
  end

  it "normalizes email and authenticates with the password digest" do
    user.save!

    expect(user.email).to eq("user@example.com")
    expect(user.authenticate("password123")).to eq(user)
    expect(user.authenticate("wrong-password")).to be false
  end

  it "creates exactly one wallet for the user" do
    user.save!

    expect(user.wallet).to be_persisted
    expect(user.wallet.owner).to eq(user)
    expect { Wallet.create!(owner: user) }.to raise_error(ActiveRecord::RecordInvalid)
  end

  it "requires a valid unique email and a name" do
    user.email = "invalid"
    user.name = nil

    expect(user).not_to be_valid
    expect(user.errors).to include(:name, :email)
  end
end
