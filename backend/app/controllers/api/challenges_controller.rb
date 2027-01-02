class Api::ChallengesController < Api::BaseController
  before_action :require_authentication

  def index
    first, eras = list(Economy::Challenges::SHOWN), list(Economy::EraChallenges::LIST)
    render json: { data: { done: first[:done] + eras[:done], total: first[:total] + eras[:total], challenges: first[:challenges], eras: } }
  end

  private

  def list(shown)
    challenges = Economy::Challenges.shown_to(current_user, shown).map do |challenge|
      number = challenge[:number]
      challenge.slice(:number, :label).merge(done: done.include?(number), dp: Economy::ChallengePrizes.of(number))
    end
    { done: challenges.count { |challenge| challenge[:done] }, total: challenges.size, challenges: }
  end

  def done = @done ||= current_user.user_challenges.pluck(:number).to_set
end
