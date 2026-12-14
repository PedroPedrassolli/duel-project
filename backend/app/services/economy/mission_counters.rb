module Economy
  module MissionCounters
    module_function

    def backfill
      PlayerRecord.find_each do |record|
        rows = kept_duels(record.user_id)
        record.update!(mission_wins: wins(record, rows), mission_streak: streak(record, rows))
      end
      complete_reached
    end

    def wins(record, rows)
      estimate = record.player_wins + record.character_wins - rows.count { |row| row[:won] } + rows.count { |row| row[:counts] }
      [ estimate, completed_target(record.user_id) ].max
    end

    def streak(record, rows)
      current = rows.take_while { |row| row[:counts] || row[:won] }
      counted = current.count { |row| row[:counts] }
      [ record.streak - (current.size - counted), counted ].max
    end

    def kept_duels(user_id)
      MatchPlayer.where(user_id:).joins(:match).where(matches: { status: "finished" })
                 .where(Match.arel_table[:finish_reason].is_distinct_from("admin"))
                 .order("matches.finished_at DESC, matches.id DESC").pluck(:mission_win, :team, "matches.winner_team")
                 .map { |counts, team, winner| { counts:, won: winner == team } }
    end

    def completed_target(user_id)
      completed = MissionCompletion.where(user_id:, period: Missions::ONCE).pluck(:mission)
      tournaments.filter_map { |mission| mission.dig("objetivo", "vitorias") if completed.include?(mission["id"]) }.max || 0
    end

    def complete_reached
      now = Time.current
      rows = PlayerRecord.pluck(:user_id, :mission_wins).flat_map do |user_id, wins|
        tournaments.filter_map do |mission|
          { user_id:, mission: mission["id"], period: Missions::ONCE, created_at: now } if wins >= mission.dig("objetivo", "vitorias")
        end
      end
      MissionCompletion.insert_all(rows, unique_by: %i[user_id mission period]) if rows.any?
    end

    def tournaments = Missions.all.select { |mission| mission["objetivo"].key?("vitorias") && !mission.key?("premio") }
  end
end
