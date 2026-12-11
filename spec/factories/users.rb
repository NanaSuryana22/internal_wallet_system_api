FactoryBot.define do
  factory :user do
    sequence(:name) { |number| "User #{number}" }
    sequence(:email) { |number| "user-#{number}@example.com" }
    password { "password123" }
  end
end
