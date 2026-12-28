require "test_helper"
require Rails.root.join("db/migrate/20261228230000_pay_prizes_of_completed_challenges")

class PayPrizesOfCompletedChallengesTest < ActiveSupport::TestCase
  def player(name, numbers, match: nil)
    User.create!(email: "#{name}@example.com", password: "duelista123", nickname: name, age_group: "18+").tap do |user|
      numbers.each { |number| user.user_challenges.create!(number:, match:) }
    end
  end

  def pay = ActiveRecord::Migration.suppress_messages { PayPrizesOfCompletedChallenges.new.pay_who_already_completed }

  it "quem já tinha desafio concluído recebe a soma dos prêmios, uma vez só, sem subir de nível" do
    veteran = player("Veterano", [ 27, 71, 35 ])
    beginner = player("Novato", [])
    2.times { pay }

    assert_equal [ [ 2_200, "challenge", "desafios_ja_concluidos" ] ], veteran.dp_transactions.pluck(:amount, :reason, :key)
    assert_equal [ 1, 0 ], veteran.reload.values_at(:level, :dp_earned)
    assert_empty beginner.dp_transactions
  end

  it "o valor sai do que está concluído na hora em que a migração roda, e rodar de novo não muda o saldo" do
    user = player("Ativo", [ 27 ])
    user.user_challenges.create!(number: 71)
    pay
    balance = Economy::Ledger.balance(user)
    pay

    assert_equal 700, user.dp_transactions.sum(:amount)
    assert_equal balance, Economy::Ledger.balance(user)
  end

  it "o desafio que o duelo já pagou não entra na soma" do
    match = Match.create!(banlist: false, destiny_draw: false, seed: [ 1 ], started_at: Time.current)
    user = player("Rapido", [ 27 ], match:)
    Economy::ChallengePrizes.pay(user, [ 27 ], match)
    user.user_challenges.create!(number: 71)
    pay

    assert_equal [ 200, 500 ], user.dp_transactions.order(:id).pluck(:amount)
  end
end
