class Api::StarterDecksController < Api::BaseController
  before_action :require_authentication

  def create
    starter = Decks::EraStarter.shown_to(current_user).find { |deck| deck.era == params.expect(:era) }
    return not_found unless starter

    render json: { data: { deck_id: starter.give_to(current_user)&.id } }
  rescue Decks::EraStarter::Refused => error
    render_error(:unprocessable_content, error.message)
  end
end
