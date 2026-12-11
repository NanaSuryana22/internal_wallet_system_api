class Credit < WalletTransaction
  validates :target_wallet, presence: true
  validate :source_wallet_must_be_nil

  private

  def source_wallet_must_be_nil
    errors.add(:source_wallet, "must be nil") if source_wallet_id.present?
  end
end
