require "test_helper"

class Economy::LevelRecountTest < ActiveSupport::TestCase
  let(:since) { Time.utc(2026, 12, 6, 16, 42, 28) }

  def player(nickname, level:, before: 0, after: 0)
    user = User.create!(email: "#{nickname.downcase}@example.com", password: "duelista123", nickname:, age_group: "18+")
    travel_to(since - 1.day) { Economy::Ledger.post!(user, before, reason: "duel", key: "partida:antes") } if before.positive?
    travel_to(since + 1.day) do
      Economy::Ledger.post!(user, after, reason: "duel", key: "partida:depois") if after.positive?
      Economy::Ledger.post!(user, 5_000, reason: "admin", key: "admin:1")
    end
    user.tap { |record| record.update!(level:) }
  end

  it "quem estava acima da curva ganha 1 nível a cada 1.200 DP ganhos depois da mudança e 100 DP por nível" do
    pedro = player("Pedro", level: 26, before: 7_500, after: 10_000)
    Economy::LevelRecount.call(since:)

    assert_equal [ 34, 17_100, 17_500 ], pedro.reload.slice(:level, :level_started_dp, :dp_earned).values
    assert_equal [ 800, "nivel:34", "ajuste da regra de nível" ], pedro.dp_transactions.last.slice(:amount, :key, :note).values
    assert_equal 17_500 + 5_000 + 800, Economy::Ledger.balance(pedro)
  end

  it "quem chegou depois da mudança fica como estava, com o mesmo progresso" do
    syrus = player("Syrus", level: 3, after: 2_994)
    Economy::LevelRecount.call(since:)

    assert_equal [ 3, 2_400 ], syrus.reload.slice(:level, :level_started_dp).values
    assert_equal "admin", syrus.dp_transactions.last.reason
  end

  it "ninguém desce: acima da conta, o nível fica e o próximo custa 1.200 DP a partir de agora" do
    chumley = player("Chumley", level: 10, after: 1_000)
    alexis = player("Alexis", level: 1)
    Economy::LevelRecount.call(since:)

    assert_equal [ [ 10, 1_000 ], [ 1, 0 ] ], [ chumley, alexis ].map { |user| user.reload.slice(:level, :level_started_dp).values }
    assert_equal 1, Economy::Level.gained(chumley.tap { |user| user.update!(dp_earned: 2_200) })
  end
end
