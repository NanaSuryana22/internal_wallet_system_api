class AddWalletTransactionIntegrityConstraints < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :wallet_transactions,
      "amount > 0",
      name: "wallet_transactions_amount_positive"

    add_check_constraint :wallet_transactions,
      "(type = 'Credit' AND source_wallet_id IS NULL AND target_wallet_id IS NOT NULL) OR " \
      "(type = 'Debit' AND source_wallet_id IS NOT NULL AND target_wallet_id IS NULL) OR " \
      "(type = 'Transfer' AND source_wallet_id IS NOT NULL AND target_wallet_id IS NOT NULL " \
      "AND source_wallet_id <> target_wallet_id)",
      name: "wallet_transactions_wallets_match_type"

    add_index :users, "LOWER(email)",
      unique: true,
      name: "index_users_on_lower_email"
  end
end
