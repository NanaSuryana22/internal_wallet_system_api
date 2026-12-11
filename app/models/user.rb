class User < ApplicationRecord
  has_one :wallet, as: :owner, dependent: :restrict_with_error

  has_secure_password

  before_validation :normalize_email
  after_create :create_wallet

  validates :name, presence: true
  validates :email,
    presence: true,
    uniqueness: { case_sensitive: false },
    format: { with: URI::MailTo::EMAIL_REGEXP }

  private

  def normalize_email
    self.email = email.strip.downcase if email
  end
end
