require "rails_helper"
require "securerandom"

RSpec.describe "Concurrent wallet withdrawals", type: :model do
  self.use_transactional_tests = false

  let!(:user) do
    User.create!(
      name: "Concurrent User",
      email: "concurrent-#{SecureRandom.hex(8)}@example.com",
      password: "password123"
    )
  end
  let(:wallet) { user.wallet }

  before do
    Credit.create!(target_wallet: wallet, amount: "100.00")
  end

  after do
    wallet_id = wallet.id
    WalletTransaction
      .where(source_wallet_id: wallet_id)
      .or(WalletTransaction.where(target_wallet_id: wallet_id))
      .destroy_all
    wallet.destroy!
    user.delete
  end

  it "serializes competing withdrawals so the balance cannot become negative" do
    outcomes = Queue.new
    threads = 2.times.map do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          begin
            outcomes << WalletOperations::Withdraw.call(
              wallet: Wallet.find(wallet.id),
              amount: "80.00"
            )
          rescue WalletOperations::Errors::InsufficientBalance
            outcomes << :insufficient_balance
          rescue StandardError => error
            outcomes << error
          end
        end
      end
    end
    threads.each(&:join)
    results = 2.times.map { outcomes.pop }
    results.grep(StandardError).each { |error| raise error }

    expect(results.count { |result| result.is_a?(Debit) }).to eq(1)
    expect(results).to include(:insufficient_balance)
    expect(wallet.reload.balance).to eq(BigDecimal("20.00"))
  end
end
