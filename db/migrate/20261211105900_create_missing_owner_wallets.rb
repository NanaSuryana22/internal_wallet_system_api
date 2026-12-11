class CreateMissingOwnerWallets < ActiveRecord::Migration[8.1]
  def up
    {
      "User" => "users",
      "Team" => "teams",
      "Stock" => "stocks"
    }.each do |owner_type, table_name|
      execute <<~SQL
        INSERT INTO wallets (owner_type, owner_id, created_at, updated_at)
        SELECT '#{owner_type}', owners.id, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
        FROM #{table_name} AS owners
        ON CONFLICT (owner_type, owner_id) DO NOTHING
      SQL
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration,
      "Cannot identify which owner wallets were created by this migration."
  end
end
