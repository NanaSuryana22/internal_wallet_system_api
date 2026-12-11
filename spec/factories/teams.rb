FactoryBot.define do
  factory :team do
    sequence(:name) { |number| "Team #{number}" }
  end
end
