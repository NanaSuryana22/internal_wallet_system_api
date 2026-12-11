require 'rails_helper'

RSpec.describe Team, type: :model do
  it "creates one wallet for the team" do
    team = described_class.create!(name: "Engineering")

    expect(team.wallet).to be_persisted
    expect(team.wallet.owner).to eq(team)
  end

  it "requires a name" do
    expect(described_class.new).not_to be_valid
  end
end
