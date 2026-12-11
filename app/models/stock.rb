class Stock < ApplicationRecord
  has_one :wallet, as: :owner, dependent: :restrict_with_error

  after_create :create_wallet

  before_validation :normalize_symbol

  validates :name, :symbol, presence: true
  validates :symbol, uniqueness: { case_sensitive: false }

  private

  def normalize_symbol
    self.symbol = symbol.strip.upcase if symbol
  end
end
