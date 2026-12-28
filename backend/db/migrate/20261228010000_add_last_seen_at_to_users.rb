class AddLastSeenAtToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :last_seen_at, :datetime, null: false, default: -> { "CURRENT_TIMESTAMP" }
    fill_from_history
  end

  def down = remove_column(:users, :last_seen_at)

  def fill_from_history
    execute <<~SQL
      UPDATE users
      SET last_seen_at = GREATEST(
        created_at,
        (SELECT max(GREATEST(created_at, confirmed_at)) FROM sessions WHERE user_id = users.id),
        (SELECT max(created_at) FROM dp_transactions WHERE user_id = users.id AND reason <> 'admin')
      )
    SQL
  end
end
