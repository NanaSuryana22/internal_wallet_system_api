class WalletTransaction < ApplicationRecord
  belongs_to :source_wallet,
    class_name: "Wallet",
    optional: true

  belongs_to :target_wallet,
    class_name: "Wallet",
    optional: true

  validate :validate_amount
  validates :reference, uniqueness: true, allow_nil: true, allow_blank: true

  private

  def validate_amount
    value = BigDecimal(amount_before_type_cast.to_s, exception: false)
    unless value.is_a?(BigDecimal) && value.finite?
      errors.add(:amount, "must be a finite number")
      return
    end

    errors.add(:amount, "must be greater than zero") unless value.positive?
    errors.add(:amount, "must have at most 2 decimal places") unless value.round(2) == value
    errors.add(:amount, "exceeds the maximum supported value") unless value < BigDecimal("1e18")
  end
end
