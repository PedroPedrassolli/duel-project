class Api::DailyMissionsController < Api::BaseController
  before_action :require_authentication

  def index
    render json: { data: Economy::DailyMissions.new(current_user).progress, meta: { hint: Economy::AntiFarm.daily_hint } }
  end
end
