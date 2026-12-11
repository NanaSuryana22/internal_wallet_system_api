class Transfer < WalletTransaction
  validates :source_wallet, presence: true
  validates :target_wallet, presence: true
  validate :wallets_must_differ

  private

  def wallets_must_differ
    return unless source_wallet && target_wallet
    return unless source_wallet == target_wallet

    errors.add(:target_wallet, "must be different from source wallet")
  end
end
