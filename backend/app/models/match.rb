class Match < ApplicationRecord
  belongs_to :room, optional: true
  has_many :players, -> { order(:team) }, class_name: "MatchPlayer", inverse_of: :match, dependent: :delete_all
  has_many :responses, -> { order(:seq) }, class_name: "MatchResponse", inverse_of: :match, dependent: :delete_all, autosave: false

  validates :status, inclusion: { in: %w[dueling finished] }

  def self.current_for(user)
    includes(:room).joins(room: :players).find_by(status: "dueling", room_players: { user_id: user.id }) || against_character(user)
  end

  def self.against_character(user) = joins(:players).find_by(status: "dueling", room_id: nil, match_players: { user_id: user.id })

  def start!
    codes = players.flat_map(&:codes)
    update!(pendulum: Duel::Engine.pendulum?(codes), links: Duel::Engine.links?(codes))
    Matches::Game.new(self).start!
  end

  def vrains? = VrainsEra.open? || (VrainsEra.for_admins? && User.exists?(id: players.map(&:user_id), role: "admin"))

  def dueling? = status == "dueling"

  def bot = players.find { |player| player.character.present? }

  def ends_at = duel_minutes && started_at + duel_minutes.minutes
end
