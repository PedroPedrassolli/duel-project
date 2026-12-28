class Api::ChallengesController < Api::BaseController
  before_action :require_authentication

  def index
    render json: { data: { **list(Economy::Challenges::SHOWN), eras: list(Economy::EraChallenges::LIST) } }
  end

  private

  def list(shown)
    challenges = shown.map do |challenge|
      number = challenge[:number]
      challenge.slice(:number, :label).merge(done: done.include?(number), dp: Economy::ChallengePrizes.of(number))
    end
    { done: challenges.count { |challenge| challenge[:done] }, total: challenges.size, challenges: }
  end

  def done = @done ||= current_user.user_challenges.pluck(:number).to_set
end
