class AddMissionCountsToPlayerRecords < ActiveRecord::Migration[8.1]
  def change
    add_column :player_records, :mission_counts, :jsonb, null: false, default: {}
  end
end
