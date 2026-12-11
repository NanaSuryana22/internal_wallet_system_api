class Wallet < ApplicationRecord
  belongs_to :owner, polymorphic: true

  validates :owner, presence: true
  validates :owner_id, uniqueness: { scope: :owner_type }

  has_many :incoming_transactions,
    class_name: "WalletTransaction",
    foreign_key: :target_wallet_id

  has_many :outgoing_transactions,
    class_name: "WalletTransaction",
    foreign_key: :source_wallet_id

  def balance
    incoming_transactions.sum(:amount) -
      outgoing_transactions.sum(:amount)
  end
end
