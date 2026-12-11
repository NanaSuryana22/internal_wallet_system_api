FactoryBot.define do
  factory :wallet_transaction do
    type { "" }
    source_wallet_id { "" }
    target_wallet_id { "" }
    amount { "9.99" }
    reference { "MyString" }
    description { "MyText" }
  end
end
