class CompleteEasierTournaments < ActiveRecord::Migration[8.1]
  def up = complete_who_already_won

  def complete_who_already_won
    execute <<~SQL
      INSERT INTO mission_completions (user_id, mission, period, created_at)
      SELECT player_records.user_id, tournaments.mission, 'once', now()
      FROM player_records
      JOIN (VALUES ('torneio_ra_yellow', 20), ('torneio_obelisk_blue', 30)) AS tournaments (mission, wins)
        ON player_records.mission_wins >= tournaments.wins
      ON CONFLICT DO NOTHING
    SQL
  end
end
