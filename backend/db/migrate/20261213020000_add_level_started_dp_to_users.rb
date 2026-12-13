class AddLevelStartedDpToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :level_started_dp, :integer, default: 0, null: false
    User.reset_column_information
    Economy::LevelRecount.call(since: Time.utc(2026, 12, 6, 16, 42, 28))
  end

  def down
    remove_column :users, :level_started_dp
  end
end
