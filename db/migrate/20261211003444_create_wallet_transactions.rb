class CreateWalletTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :wallet_transactions do |t|
      t.string :type, null: false

      t.references :source_wallet,
        foreign_key: { to_table: :wallets }

      t.references :target_wallet,
        foreign_key: { to_table: :wallets }

      t.decimal :amount,
        precision: 20,
        scale: 2,
        null: false

      t.string :reference
      t.text :description

      t.timestamps
    end

    add_index :wallets, [:owner_type, :owner_id], unique: true
    add_index :wallet_transactions, :reference, unique: true
  end
end
