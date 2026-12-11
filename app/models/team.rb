class Team < ApplicationRecord
  has_one :wallet, as: :owner, dependent: :restrict_with_error

  after_create :create_wallet

  validates :name, presence: true
end
