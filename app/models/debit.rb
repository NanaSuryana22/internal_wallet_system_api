class Debit < WalletTransaction
  validates :source_wallet, presence: true
  validate :target_wallet_must_be_nil

  private

  def target_wallet_must_be_nil
    errors.add(:target_wallet, "must be nil") if target_wallet_id.present?
  end
end
