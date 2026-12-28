require "test_helper"
require Rails.root.join("db/migrate/20261228190000_complete_easier_tournaments")

class CompleteEasierTournamentsTest < ActiveSupport::TestCase
  def player(wins)
    User.create!(email: "#{wins}@example.com", password: "duelista123", nickname: "Venceu#{wins}", age_group: "18+").tap do |user|
      PlayerRecord.create!(user:, mission_wins: wins)
    end
  end

  def completed(user) = user.mission_completions.order(:mission).pluck(:mission, :period)

  it "quem já passou da conta nova recebe o torneio, uma vez só, e quem já tinha continua com ele" do
    almost, ra, both = [ 19, 20, 32 ].map { |wins| player(wins) }
    older = both.mission_completions.create!(mission: "torneio_ra_yellow", period: "once")
    2.times { ActiveRecord::Migration.suppress_messages { CompleteEasierTournaments.new.complete_who_already_won } }

    assert_empty completed(almost)
    assert_equal [ %w[torneio_ra_yellow once] ], completed(ra)
    assert_equal [ %w[torneio_obelisk_blue once], %w[torneio_ra_yellow once] ], completed(both)
    assert_equal older, both.mission_completions.find_by(mission: "torneio_ra_yellow")
  end
end
