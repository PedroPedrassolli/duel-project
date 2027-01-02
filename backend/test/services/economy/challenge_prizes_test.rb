require "test_helper"

class Economy::ChallengePrizesTest < ActiveSupport::TestCase
  let(:user) { User.create!(email: "jaden@example.com", password: "duelista123", nickname: "JadenYuki", age_group: "18+") }
  let(:shown) { (Economy::Challenges::SHOWN + Economy::EraChallenges::LIST).pluck(:number) }

  it "cada desafio que aparece tem uma dificuldade só, e o prêmio sobe com ela" do
    listed = Economy::ChallengePrizes::EASY + Economy::ChallengePrizes::HARD

    assert_equal listed.uniq, listed
    assert_empty listed - shown
    assert_equal({ "facil" => 8, "media" => 75, "dificil" => 55 }, shown.map { |number| Economy::ChallengePrizes.difficulty(number) }.tally.slice("facil", "media", "dificil"))
    assert_equal [ 200, 500, 1_500 ], [ 27, 71, 35 ].map { |number| Economy::ChallengePrizes.of(number) }
  end

  it "os desafios do mesmo duelo viram um lançamento só, que não sobe o nível nem se repete" do
    match = Match.create!(banlist: false, destiny_draw: false, seed: [ 1 ], started_at: Time.current)
    2.times { assert_equal [ 200, 1_500 ], Economy::ChallengePrizes.pay(user, [ 27, 35 ], match).pluck(:dp) }

    assert_equal [ [ 1_700, "challenge", 1_700 ] ], user.dp_transactions.pluck(:amount, :reason, :balance_after)
    assert_equal 0, user.reload.dp_earned
  end

  it "sem desafio novo, nada entra no extrato" do
    assert_empty Economy::ChallengePrizes.pay(user, [], Match.create!(banlist: false, destiny_draw: false, seed: [ 1 ], started_at: Time.current))
    assert_empty user.dp_transactions
  end
end
