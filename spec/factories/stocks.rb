FactoryBot.define do
  factory :stock do
    sequence(:symbol) { |number| "STK#{number}" }
    sequence(:name) { |number| "Stock #{number}" }
  end
end
