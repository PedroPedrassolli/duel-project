class PayPrizesOfCompletedChallenges < ActiveRecord::Migration[8.1]
  def up = pay_who_already_completed

  def pay_who_already_completed
    paid = DpTransaction.where(reason: "challenge").where.not(ref_id: nil).pluck(:ref_id)
    UserChallenge.where(match_id: nil).or(UserChallenge.where.not(match_id: paid)).includes(:user).group_by(&:user).each do |user, challenges|
      dp = challenges.sum { |challenge| Economy::ChallengePrizes.of(challenge.number) }
      Economy::Ledger.post!(user, dp, reason: "challenge", key: "desafios_ja_concluidos")
    end
  end
end
