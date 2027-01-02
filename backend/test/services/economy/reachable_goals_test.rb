require "test_helper"

class Economy::ReachableGoalsTest < ActiveSupport::TestCase
  include OpenVrains

  it "com o VRAINS fechado ou aberto, partindo de uma conta nova, todo pacote abre, e toda missão e todo desafio dá para cumprir" do
    Catalog::Importer.new.run
    [ 128, 138 ].each do |challenges|
      assert_equal challenges, Economy::Challenges.shown_to(nil).size
      walk = NewAccountWalk.new

      assert_empty walk.impossible_challenges.map { |number| Economy::Challenges.label(number) }
      assert_empty walk.impossible_missions
      assert_empty walk.closed_with_codes.map(&:name)
      assert_equal [ "Frota Estelar", "Midday Constellation" ], walk.closed.map(&:name).sort
      open_vrains
    end
  end

  it "os contadores dos desafios e das missões de hoje são os que o duelo conta" do
    source = Rails.root.join("app/services/duel/stats.rb").read
    daily = Economy::DailyMissions.all.map { |mission| mission["objetivo"].keys.sole }.grep_v(/\A(duelos|vitorias)/)
    names = [ *Economy::Challenges::COUNTS.map(&:first), *daily, "yata_turns", "coin_streak" ]

    assert_empty names.reject { |name| source.include?("\"#{name}\"") }
  end
end
