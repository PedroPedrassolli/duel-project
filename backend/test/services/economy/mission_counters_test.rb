require "test_helper"

class Economy::MissionCountersTest < ActiveSupport::TestCase
  let(:jaden) { User.create!(email: "jaden@example.com", password: "duelista123", nickname: "Jaden", age_group: "18+") }

  def kept(result, counts: result == :win, at: Time.current)
    match = Match.create!(mode: "1x1", banlist: true, destiny_draw: false, seed: [ 1 ], started_at: at - 10.minutes, finished_at: at,
                          status: "finished", finish_reason: "duel", winner_team: result == :win ? 0 : 1)
    match.players.create!(user: jaden, team: 0, seat: 0, deck: {}, mission_win: counts)
  end

  def counters = PlayerRecord.find_by!(user: jaden).values_at(:mission_wins, :mission_streak)

  it "soma as vitórias que já saíram do banco às que contam nos duelos que ficaram" do
    PlayerRecord.create!(user: jaden, player_wins: 40, character_wins: 5, streak: 2)
    kept(:loss, at: 3.days.ago)
    kept(:win, at: 2.days.ago)
    kept(:win, counts: false, at: 1.day.ago)
    kept(:win)

    Economy::MissionCounters.backfill

    assert_equal [ 44, 2 ], counters
  end

  it "a sequência que vem de antes dos duelos guardados continua, sem as vitórias curtas" do
    PlayerRecord.create!(user: jaden, player_wins: 12, streak: 12)
    kept(:win, at: 1.day.ago)
    kept(:win, counts: false)

    Economy::MissionCounters.backfill

    assert_equal [ 11, 11 ], counters
  end

  it "nunca fica abaixo do torneio já concluído e conclui o torneio de quem já passou do alvo" do
    PlayerRecord.create!(user: jaden, player_wins: 35)
    MissionCompletion.create!(user: jaden, mission: "torneio_ra_yellow", period: Economy::Missions::ONCE)

    Economy::MissionCounters.backfill
    Economy::MissionCounters.backfill

    assert_equal 35, counters.first
    assert_equal %w[torneio_ra_yellow torneio_slifer_red], jaden.mission_completions.order(:mission).pluck(:mission)

    PlayerRecord.find_by!(user: jaden).update!(player_wins: 20)
    MissionCompletion.create!(user: jaden, mission: "torneio_obelisk_blue", period: Economy::Missions::ONCE)
    Economy::MissionCounters.backfill

    assert_equal 60, counters.first
  end
end
