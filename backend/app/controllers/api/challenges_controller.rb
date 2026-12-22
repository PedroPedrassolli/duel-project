class Api::ChallengesController < Api::BaseController
  before_action :require_authentication

  def index
    data = list(Economy::Challenges::SHOWN)
    data[:eras] = list(Economy::EraChallenges::LIST) if NewEras.open_to?(current_user)
    render json: { data: }
  end

  private

  def list(shown)
    challenges = shown.map do |challenge|
      challenge.slice(:number, :label).merge(done: done.include?(challenge[:number]), possible: challenge[:check].present?)
    end
    { done: challenges.count { |challenge| challenge[:done] }, total: challenges.size, challenges: }
  end

  def done = @done ||= current_user.user_challenges.pluck(:number).to_set
end
